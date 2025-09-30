// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

import "forge-std/Script.sol";
import "forge-std/console.sol";
import {BoringVault} from "../src/base/BoringVault.sol";
import {ManagerWithMerkleVerification} from "../src/base/Roles/ManagerWithMerkleVerification.sol";
import {TellerWithMultiAssetSupport} from "../src/base/Roles/TellerWithMultiAssetSupport.sol";
import {AccountantWithRateProviders} from "../src/base/Roles/AccountantWithRateProviders.sol";
import {MinimalRebalancingStrategy} from "../src/custom/contracts/strategies/MinimalRebalancingStrategy.sol";
import {AaveBaseAdapter} from "../src/custom/contracts/adapters/AaveBaseAdapter.sol";
import {UniswapV3SwapAdapter} from "../src/custom/contracts/adapters/UniswapV3SwapAdapter.sol";
import {DecoderAndSanitizer_CustomVault} from "../src/custom/contracts/decoders/DecoderAndSanitizer_CustomVault.sol";

/// @title DeployMinimalVault
/// @notice Simple deployment script for minimal rebalancing vault
contract DeployMinimalVault is Script {
    // ========================================= CONSTANTS =========================================
    
    // Base mainnet addresses
    address constant USDC = 0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913;
    address constant cbBTC = 0xcbB7C0000aB88B473b1f5aFd9ef808440eed33Bf;
    address constant wstETH = 0xc1CBa3fCea344f92D9239c08C0568f6F2F0ee452;
    address constant WETH_ADDR = 0x4200000000000000000000000000000000000006;
    
    // Protocol addresses
    address constant AAVE_POOL_PROVIDER = 0xe20fCBdBfFC4Dd138cE8b2E6FBb6CB49777ad64D;
    address constant UNISWAP_V3_ROUTER = 0x2626664c2603336E57B271c5C0b26F421741e481;
    
    // Chainlink price feeds (Base mainnet)
    address constant USDC_USD_FEED = 0xfcF82bFa2485253263969167583Ea4de09e9993b;
    address constant cbBTC_USD_FEED = 0x64c911996D3c6aC71f9b455B1E8E7266BcbD848F;
    address constant WETH_USD_FEED = 0x71041dddad3595F9CEd3DcCFBe3D1F4b0a16Bb70;
    address constant wstETH_USD_FEED = 0x56038D3998C42db18ba3B821bD1EbaB9B678e657;
    
    // Deployment configuration
    string constant VAULT_NAME = "Minimal Rebalancing Vault";
    string constant VAULT_SYMBOL = "MRV";
    uint8 constant VAULT_DECIMALS = 6;
    
    // ========================================= MAIN DEPLOYMENT =========================================
    
    function run() external {
        console.log("Starting minimal vault deployment...");
        console.log("Chain ID:", block.chainid);
        console.log("Deployer:", msg.sender);
        
        // Set owner to deployer address
        address owner = msg.sender;
        address platformFeeRecipient = msg.sender;
        
        // Start broadcasting transactions - keep this open for ALL operations
        vm.startBroadcast();
        
        // Deploy core contracts
        address vault = _deployVault(owner);
        address manager = _deployManager(vault, owner);
        address accountant = _deployAccountant(vault, owner, platformFeeRecipient);
        address teller = _deployTeller(vault, accountant, owner);
        
        // Deploy custom contracts
        address aaveAdapter = _deployAaveAdapter(vault);
        address swapAdapter = _deploySwapAdapter(vault);
        address decoder = _deployDecoder(aaveAdapter, swapAdapter, vault);
        address strategy = _deployStrategy(vault, aaveAdapter, swapAdapter);
        
        // Stop broadcasting
        vm.stopBroadcast();
        
        console.log("=== DEPLOYMENT COMPLETE ===");
        console.log("Vault:", vault);
        console.log("Manager:", manager);
        console.log("Teller:", teller);
        console.log("Accountant:", accountant);
        console.log("Strategy:", strategy);
        console.log("Aave Adapter:", aaveAdapter);
        console.log("Swap Adapter:", swapAdapter);
        console.log("Decoder:", decoder);
        console.log("=== CONFIGURATION REQUIRED ===");
        console.log("Run ConfigureDeployedVault.s.sol to complete setup");
    }
    
    // ========================================= DEPLOYMENT FUNCTIONS =========================================
    
    function _deployVault(address owner) internal returns (address vault) {
        console.log("Deploying BoringVault...");
        vault = address(new BoringVault(
            owner,
            VAULT_NAME,
            VAULT_SYMBOL,
            VAULT_DECIMALS
        ));
        console.log("BoringVault deployed at:", vault);
    }
    
    function _deployManager(address vault, address owner) internal returns (address manager) {
        console.log("Deploying ManagerWithMerkleVerification...");
        manager = address(new ManagerWithMerkleVerification(
            owner,
            vault,
            address(0) // Balancer vault (not used in this deployment)
        ));
        console.log("ManagerWithMerkleVerification deployed at:", manager);
    }
    
    function _deployTeller(address vault, address accountant, address owner) internal returns (address teller) {
        console.log("Deploying TellerWithMultiAssetSupport...");
        teller = address(new TellerWithMultiAssetSupport(
            owner,
            vault,
            accountant, // Accountant address
            WETH_ADDR // WETH address
        ));
        console.log("TellerWithMultiAssetSupport deployed at:", teller);
    }
    
    function _deployAccountant(address vault, address owner, address platformFeeRecipient) internal returns (address accountant) {
        console.log("Deploying AccountantWithRateProviders...");
        accountant = address(new AccountantWithRateProviders(
            owner,
            vault,
            platformFeeRecipient, // Payout address
            1e6, // Starting exchange rate (1:1) - USDC has 6 decimals
            USDC, // Base asset
            1000, // Allowed exchange rate change upper (10%)
            1000, // Allowed exchange rate change lower (10%)
            3600, // Minimum update delay (1 hour)
            100, // Platform fee bps (1%)
            1000 // Performance fee bps (10%)
        ));
        console.log("AccountantWithRateProviders deployed at:", accountant);
    }
    
    function _deployAaveAdapter(address vault) internal returns (address aaveAdapter) {
        console.log("Deploying AaveBaseAdapter...");
        address[] memory supportedAssets = new address[](3);
        supportedAssets[0] = USDC;
        supportedAssets[1] = cbBTC;
        supportedAssets[2] = wstETH;
        
        aaveAdapter = address(new AaveBaseAdapter(vault, AAVE_POOL_PROVIDER, supportedAssets));
        console.log("AaveBaseAdapter deployed at:", aaveAdapter);
    }
    
    function _deploySwapAdapter(address vault) internal returns (address swapAdapter) {
        console.log("Deploying UniswapV3SwapAdapter...");
        swapAdapter = address(new UniswapV3SwapAdapter(vault, UNISWAP_V3_ROUTER, 300));
        console.log("UniswapV3SwapAdapter deployed at:", swapAdapter);
    }
    
    function _deployDecoder(address aaveAdapter, address swapAdapter, address vault) internal returns (address decoder) {
        console.log("Deploying DecoderAndSanitizer_CustomVault...");
        address[] memory assets = new address[](3);
        assets[0] = USDC;
        assets[1] = cbBTC;
        assets[2] = wstETH;
        
        address[] memory tokens = new address[](4);
        tokens[0] = USDC;
        tokens[1] = cbBTC;
        tokens[2] = wstETH;
        tokens[3] = WETH_ADDR;
        
        uint24[] memory feeTiers = new uint24[](3);
        feeTiers[0] = 100;
        feeTiers[1] = 500;
        feeTiers[2] = 3000;
        
        decoder = address(new DecoderAndSanitizer_CustomVault(
            aaveAdapter,
            swapAdapter,
            vault,
            assets,
            tokens,
            feeTiers,
            300 // max deadline delay
        ));
        console.log("DecoderAndSanitizer_CustomVault deployed at:", decoder);
    }
    
    function _deployStrategy(address vault, address aaveAdapter, address swapAdapter) internal returns (address strategy) {
        console.log("Deploying MinimalRebalancingStrategy...");
        
        // Create asset configurations
        MinimalRebalancingStrategy.AssetConfig memory usdcConfig = MinimalRebalancingStrategy.AssetConfig({
            token: USDC,
            feed: USDC_USD_FEED,
            targetBps: 3000 // 30%
        });
        
        MinimalRebalancingStrategy.AssetConfig memory cbbtcConfig = MinimalRebalancingStrategy.AssetConfig({
            token: cbBTC,
            feed: cbBTC_USD_FEED,
            targetBps: 4000 // 40%
        });
        
        MinimalRebalancingStrategy.AssetConfig memory wstethConfig = MinimalRebalancingStrategy.AssetConfig({
            token: wstETH,
            feed: wstETH_USD_FEED,
            targetBps: 3000 // 30%
        });
        
        MinimalRebalancingStrategy.AssetConfig memory wethConfig = MinimalRebalancingStrategy.AssetConfig({
            token: WETH_ADDR,
            feed: WETH_USD_FEED,
            targetBps: 0 // Not used in rebalancing
        });
        
        // Create strategy configuration
        MinimalRebalancingStrategy.StrategyConfig memory config = MinimalRebalancingStrategy.StrategyConfig({
            rebalanceThresholdBps: 1000, // 10%
            maxSlippageBps: 50, // 0.5%
            minTradeUSDC: 1000e6, // $1000
            oracleStalenessThreshold: 3600 // 1 hour
        });
        
        strategy = address(new MinimalRebalancingStrategy(
            vault,
            aaveAdapter,
            swapAdapter,
            usdcConfig,
            cbbtcConfig,
            wstethConfig,
            wethConfig,
            config
        ));
        console.log("MinimalRebalancingStrategy deployed at:", strategy);
    }
    
}