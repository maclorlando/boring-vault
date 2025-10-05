// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

import {BoringVault, Auth} from "src/base/BoringVault.sol";
import {ManagerWithMerkleVerification} from "src/base/Roles/ManagerWithMerkleVerification.sol";
import {TellerWithMultiAssetSupport} from "src/base/Roles/TellerWithMultiAssetSupport.sol";
import {AccountantWithRateProviders} from "src/base/Roles/AccountantWithRateProviders.sol";
import {DelayedWithdraw} from "src/base/Roles/DelayedWithdraw.sol";
import {RolesAuthority, Authority} from "@solmate/auth/authorities/RolesAuthority.sol";
import {ArcticArchitectureLens} from "src/helper/ArcticArchitectureLens.sol";
import {AutoRebalancingVaultDecoderAndSanitizer} from "src/custom/contracts/decoders/AutoRebalancingVaultDecoderAndSanitizer.sol";
import {AaveBaseAdapter} from "src/custom/contracts/adapters/AaveBaseAdapter.sol";
import {UniswapV3SwapAdapter} from "src/custom/contracts/adapters/UniswapV3SwapAdapter.sol";
import {ERC20} from "@solmate/tokens/ERC20.sol";
import "forge-std/console.sol";
import "forge-std/Script.sol";

contract DeployAutoRebalancingVaultScript is Script {
    uint256 public privateKey;
    address public owner;
    
    // Asset addresses on Base
    address public constant USDC = 0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913;
    address public constant cbBTC = 0x2AE3F1EC7F1F5012aFE33124D65A491155c54755;
    address public constant wstETH = 0xc1CBa3fCea344f92D9239c08C0568f6F2F0ee452;
    address public constant WETH = 0x4200000000000000000000000000000000000006;
    
    // Core Arctic Architecture contracts
    BoringVault public vault;
    ManagerWithMerkleVerification public manager;
    TellerWithMultiAssetSupport public teller;
    AccountantWithRateProviders public accountant;
    DelayedWithdraw public delayedWithdraw;
    RolesAuthority public rolesAuthority;
    ArcticArchitectureLens public lens;
    
    // Custom contracts
    AutoRebalancingVaultDecoderAndSanitizer public decoder;
    AaveBaseAdapter public aaveAdapter;
    UniswapV3SwapAdapter public uniswapAdapter;
    
    // Roles
    uint8 public constant MANAGER_ROLE = 1;
    uint8 public constant MINTER_ROLE = 2;
    uint8 public constant BURNER_ROLE = 3;
    uint8 public constant MANAGER_INTERNAL_ROLE = 4;
    uint8 public constant SOLVER_ROLE = 12;
    uint8 public constant OWNER_ROLE = 8;
    uint8 public constant MULTISIG_ROLE = 9;
    uint8 public constant STRATEGIST_MULTISIG_ROLE = 10;
    uint8 public constant STRATEGIST_ROLE = 7;
    uint8 public constant UPDATE_EXCHANGE_RATE_ROLE = 11;
    
    function run() external {
        privateKey = vm.envUint("PRIVATE_KEY");
        vm.createSelectFork(vm.envString("BASE_RPC_URL"));
        
        owner = vm.addr(privateKey);

        console.log("=== DEPLOYING AUTO-REBALANCING VAULT WITH FULL ARCTIC ARCHITECTURE ===");
        console.log("Owner:", owner);
        console.log("Network: Base");

        vm.startBroadcast(privateKey);

        // ========================== DEPLOY CORE ARCTIC ARCHITECTURE ==========================
        
        // Deploy RolesAuthority
        rolesAuthority = new RolesAuthority(owner, Authority(address(0)));
        console.log("RolesAuthority deployed at:", address(rolesAuthority));
        
        // Deploy Lens
        lens = new ArcticArchitectureLens();
        console.log("Lens deployed at:", address(lens));
        
        // Deploy BoringVault
        vault = new BoringVault(
            owner,
            "Auto-Rebalancing USDC Vault",
            "ARUSDC",
            6
        );
        console.log("Vault deployed at:", address(vault));
        
        // Deploy Manager
        manager = new ManagerWithMerkleVerification(owner, address(vault), address(0));
        console.log("Manager deployed at:", address(manager));
        
        // Deploy Accountant
        accountant = new AccountantWithRateProviders(
            owner,
            address(vault),
            owner, // payout address
            1e18, // starting exchange rate
            USDC, // base asset address
            100, // allowed exchange rate change upper (1%)
            100, // allowed exchange rate change lower (1%)
            3600, // minimum update delay (1 hour)
            100, // platform fee (1%)
            100  // performance fee (1%)
        );
        console.log("Accountant deployed at:", address(accountant));
        
        // Deploy Teller
        teller = new TellerWithMultiAssetSupport(owner, address(vault), address(accountant), WETH);
        console.log("Teller deployed at:", address(teller));
        
        // Deploy DelayedWithdraw
        delayedWithdraw = new DelayedWithdraw(owner, address(vault), address(accountant), owner);
        console.log("DelayedWithdraw deployed at:", address(delayedWithdraw));

        // ========================== DEPLOY CUSTOM CONTRACTS ==========================
        
        // Deploy Aave adapter
        address[] memory supportedAssets = new address[](4);
        supportedAssets[0] = USDC;
        supportedAssets[1] = cbBTC;
        supportedAssets[2] = wstETH;
        supportedAssets[3] = WETH;

        aaveAdapter = new AaveBaseAdapter(
            address(vault),
            0x6a17735Df560799B3620F3EEd50DC6e304b1E9ab, // Aave Pool Addresses Provider on Base
            supportedAssets
        );
        console.log("Aave Adapter deployed at:", address(aaveAdapter));

        // Deploy Uniswap adapter
        uniswapAdapter = new UniswapV3SwapAdapter(
            address(vault),
            0x2626664c2603336E57B271c5C0b26F421741e481, // Uniswap V3 Router on Base
            300 // 3% max deviation
        );
        console.log("Uniswap Adapter deployed at:", address(uniswapAdapter));

        // Deploy decoder
        decoder = new AutoRebalancingVaultDecoderAndSanitizer(
            address(vault),
            0x03a520B4C90da4b5C0a96D9CD43762a42d8D3a69 // Uniswap V3 NFPM on Base
        );
        console.log("Decoder deployed at:", address(decoder));

        // ========================== SETUP ROLES ==========================
        _setupRoles();
        
        // ========================== SETUP ASSETS ==========================
        _setupAssets();
        
        // ========================== FINAL SETUP ==========================
        _finalSetup();

        vm.stopBroadcast();

        console.log("=== FULL ARCTIC ARCHITECTURE DEPLOYMENT COMPLETE ===");
        console.log("Vault Address:", address(vault));
        console.log("Manager Address:", address(manager));
        console.log("Teller Address:", address(teller));
        console.log("Accountant Address:", address(accountant));
        console.log("DelayedWithdraw Address:", address(delayedWithdraw));
        console.log("RolesAuthority Address:", address(rolesAuthority));
        console.log("Lens Address:", address(lens));
        console.log("Aave Adapter Address:", address(aaveAdapter));
        console.log("Uniswap Adapter Address:", address(uniswapAdapter));
        console.log("Decoder Address:", address(decoder));
        console.log("Auto-rebalancing vault with full Arctic Architecture is ready!");
    }
    
    function _setupRoles() internal {
        console.log("Setting up roles...");
        
        // MANAGER_ROLE capabilities
        rolesAuthority.setRoleCapability(
            MANAGER_ROLE,
            address(vault),
            bytes4(abi.encodeWithSignature("manage(address,bytes,uint256)")),
            true
        );
        rolesAuthority.setRoleCapability(
            MANAGER_ROLE,
            address(vault),
            bytes4(abi.encodeWithSignature("manage(address[],bytes[],uint256[])")),
            true
        );
        
        // MINTER_ROLE capabilities
        rolesAuthority.setRoleCapability(MINTER_ROLE, address(vault), BoringVault.enter.selector, true);
        
        // BURNER_ROLE capabilities
        rolesAuthority.setRoleCapability(BURNER_ROLE, address(vault), BoringVault.exit.selector, true);
        
        // MANAGER_INTERNAL_ROLE capabilities
        rolesAuthority.setRoleCapability(
            MANAGER_INTERNAL_ROLE,
            address(manager),
            ManagerWithMerkleVerification.manageVaultWithMerkleVerification.selector,
            true
        );
        
        // SOLVER_ROLE capabilities
        rolesAuthority.setRoleCapability(SOLVER_ROLE, address(teller), TellerWithMultiAssetSupport.bulkDeposit.selector, true);
        rolesAuthority.setRoleCapability(SOLVER_ROLE, address(teller), TellerWithMultiAssetSupport.bulkWithdraw.selector, true);
        
        // OWNER_ROLE capabilities
        rolesAuthority.setRoleCapability(OWNER_ROLE, address(vault), Auth.setAuthority.selector, true);
        rolesAuthority.setRoleCapability(OWNER_ROLE, address(vault), Auth.transferOwnership.selector, true);
        rolesAuthority.setRoleCapability(OWNER_ROLE, address(vault), BoringVault.setBeforeTransferHook.selector, true);
        
        // STRATEGIST_ROLE capabilities
        rolesAuthority.setRoleCapability(
            STRATEGIST_ROLE,
            address(manager),
            ManagerWithMerkleVerification.manageVaultWithMerkleVerification.selector,
            true
        );
        
        // UPDATE_EXCHANGE_RATE_ROLE capabilities
        rolesAuthority.setRoleCapability(
            UPDATE_EXCHANGE_RATE_ROLE,
            address(accountant),
            AccountantWithRateProviders.updateExchangeRate.selector,
            true
        );
        
        // Set users to roles
        rolesAuthority.setUserRole(address(manager), MANAGER_ROLE, true);
        rolesAuthority.setUserRole(address(manager), MANAGER_INTERNAL_ROLE, true);
        rolesAuthority.setUserRole(address(teller), MINTER_ROLE, true);
        rolesAuthority.setUserRole(address(delayedWithdraw), BURNER_ROLE, true);
        rolesAuthority.setUserRole(owner, STRATEGIST_ROLE, true);
        rolesAuthority.setUserRole(owner, OWNER_ROLE, true);
    }
    
    function _setupAssets() internal {
        console.log("Setting up assets...");
        
        // Setup USDC as deposit asset
        teller.updateAssetData(ERC20(USDC), true, false, 0);
        
        // Setup USDC as withdraw asset
        delayedWithdraw.setupWithdrawAsset(
            ERC20(USDC),
            0, // no delay
            86400, // 24 hour completion window
            0, // no fee
            100 // 1% max loss
        );
    }
    
    function _finalSetup() internal {
        console.log("Final setup...");
        
        // Set authorities
        vault.setAuthority(rolesAuthority);
        manager.setAuthority(rolesAuthority);
        accountant.setAuthority(rolesAuthority);
        teller.setAuthority(rolesAuthority);
        delayedWithdraw.setAuthority(rolesAuthority);
        
        // Set vault hook
        vault.setBeforeTransferHook(address(teller));
        
        // Set share lock period (1 hour)
        teller.setShareLockPeriod(3600);
        
        // Renounce ownership
        vault.transferOwnership(address(0));
        manager.transferOwnership(address(0));
        accountant.transferOwnership(address(0));
        teller.transferOwnership(address(0));
        delayedWithdraw.transferOwnership(address(0));
    }
    
}
