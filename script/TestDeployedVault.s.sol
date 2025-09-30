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
import {ERC20} from "@solmate/tokens/ERC20.sol";

/// @title TestDeployedVault
/// @notice Test and interact with the deployed vault system
contract TestDeployedVault is Script {
    // Your deployed contract addresses
    address constant VAULT = 0x5289E9e4D9a7cA1753a27774900CB8820f661523;
    address constant MANAGER = 0x5f19e5D7ba95AaA15FE93eC1621e477b3b769431;
    address constant ACCOUNTANT = 0x8F8AbD5c0D78854861c8F8Dc4843cdd0449bE903;
    address constant TELLER = 0xcE8467447a14D0479dA007d0e420aFe5b0d17D1a;
    address constant AAVE_ADAPTER = 0x98B174cb026d59018f698dbFbf1299318A14921a;
    address constant SWAP_ADAPTER = 0x9252090babA9f6F91164B747587aC4324aD25894;
    address constant DECODER = 0xf76704E5213EDc7e03Ff94FF65EDCc100F05ca4D;
    address constant STRATEGY = 0xF497FDe31A4EBBD28BbfF646Fbac0E7B0CdaAEF8;
    
    // Base mainnet addresses
    address constant USDC = 0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913;
    address constant cbBTC = 0xcbB7C0000aB88B473b1f5aFd9ef808440eed33Bf;
    address constant wstETH = 0xc1CBa3fCea344f92D9239c08C0568f6F2F0ee452;
    address constant WETH = 0x4200000000000000000000000000000000000006;
    
    function run() external view {
        console.log("=== TESTING DEPLOYED VAULT SYSTEM ===");
        console.log("Chain ID:");
        console.log(block.chainid);
        console.log("Deployer:");
        console.log(msg.sender);
        
        // Initialize contract instances
        BoringVault vault = BoringVault(payable(VAULT));
        ManagerWithMerkleVerification manager = ManagerWithMerkleVerification(MANAGER);
        AccountantWithRateProviders accountant = AccountantWithRateProviders(ACCOUNTANT);
        TellerWithMultiAssetSupport teller = TellerWithMultiAssetSupport(TELLER);
        // AaveBaseAdapter aaveAdapter = AaveBaseAdapter(AAVE_ADAPTER);
        // UniswapV3SwapAdapter swapAdapter = UniswapV3SwapAdapter(SWAP_ADAPTER);
        // DecoderAndSanitizer_CustomVault decoder = DecoderAndSanitizer_CustomVault(DECODER);
        MinimalRebalancingStrategy strategy = MinimalRebalancingStrategy(STRATEGY);
        
        // Test basic contract info
        _testVaultInfo(vault);
        _testStrategyInfo(strategy);
        _testOraclePrices(strategy);
        _testTellerInfo(teller);
        _testAccountantInfo(accountant);
        _testSystemIntegration(vault, manager, teller, accountant);
        
        console.log("=== TESTING COMPLETE ===");
    }
    
    function _testVaultInfo(BoringVault vault) internal view {
        console.log("\n--- VAULT INFO ---");
        console.log("Name:");
        console.log(vault.name());
        console.log("Symbol:");
        console.log(vault.symbol());
        console.log("Decimals:");
        console.log(vault.decimals());
        console.log("Total Supply:");
        console.log(vault.totalSupply());
        console.log("Owner:");
        console.log(vault.owner());
        console.log("Authority:");
        console.log(address(vault.authority()));
    }
    
    function _testStrategyInfo(MinimalRebalancingStrategy strategy) internal view {
        console.log("\n--- STRATEGY INFO ---");
        console.log("USDC Token:");
        console.log(strategy.usdcToken());
        console.log("cbBTC Token:");
        console.log(strategy.cbbtcToken());
        console.log("wstETH Token:");
        console.log(strategy.wstethToken());
        console.log("WETH Token:");
        console.log(strategy.wethToken());
        console.log("USDC Target:");
        console.log(strategy.usdcTargetBps());
        console.log("cbBTC Target:");
        console.log(strategy.cbbtcTargetBps());
        console.log("wstETH Target:");
        console.log(strategy.wstethTargetBps());
        console.log("Rebalance Threshold:");
        console.log(strategy.rebalanceThresholdBps());
        console.log("Max Slippage:");
        console.log(strategy.maxSlippageBps());
        console.log("Min Trade USDC:");
        console.log(strategy.minTradeUSDC());
    }
    
    function _testOraclePrices(MinimalRebalancingStrategy strategy) internal view {
        console.log("\n--- ORACLE PRICES ---");
        
        try strategy.getAssetPriceUSD(USDC) returns (uint256 price) {
            console.log("USDC Price:");
            console.log(price);
        } catch {
            console.log("USDC Price: Could not fetch");
        }
        
        try strategy.getAssetPriceUSD(cbBTC) returns (uint256 price) {
            console.log("cbBTC Price:");
            console.log(price);
        } catch {
            console.log("cbBTC Price: Could not fetch");
        }
        
        try strategy.getAssetPriceUSD(wstETH) returns (uint256 price) {
            console.log("wstETH Price:");
            console.log(price);
        } catch {
            console.log("wstETH Price: Could not fetch");
        }
        
        try strategy.getAssetPriceUSD(WETH) returns (uint256 price) {
            console.log("WETH Price:");
            console.log(price);
        } catch {
            console.log("WETH Price: Could not fetch");
        }
    }
    
    function _testTellerInfo(TellerWithMultiAssetSupport teller) internal view {
        console.log("\n--- TELLER INFO ---");
        console.log("Vault:");
        console.log(address(teller.vault()));
        console.log("Accountant:");
        console.log(address(teller.accountant()));
        console.log("WETH:");
        console.log(address(teller.nativeWrapper()));
        
        // Check asset support
        (bool usdcDeposits, bool usdcWithdraws, uint256 usdcPremium) = teller.assetData(ERC20(USDC));
        (bool cbbtcDeposits, bool cbbtcWithdraws, uint256 cbbtcPremium) = teller.assetData(ERC20(cbBTC));
        (bool wstethDeposits, bool wstethWithdraws, uint256 wstethPremium) = teller.assetData(ERC20(wstETH));
        
        console.log("USDC - Deposits:");
        console.log(usdcDeposits);
        console.log("USDC - Withdraws:");
        console.log(usdcWithdraws);
        console.log("USDC - Premium:");
        console.log(usdcPremium);
        console.log("cbBTC - Deposits:");
        console.log(cbbtcDeposits);
        console.log("cbBTC - Withdraws:");
        console.log(cbbtcWithdraws);
        console.log("cbBTC - Premium:");
        console.log(cbbtcPremium);
        console.log("wstETH - Deposits:");
        console.log(wstethDeposits);
        console.log("wstETH - Withdraws:");
        console.log(wstethWithdraws);
        console.log("wstETH - Premium:");
        console.log(wstethPremium);
    }
    
    function _testAccountantInfo(AccountantWithRateProviders accountant) internal view {
        console.log("\n--- ACCOUNTANT INFO ---");
        // Note: accountantState() returns a tuple, not accessible by field names
        console.log("Accountant vault:");
        console.log(address(accountant.vault()));
        console.log("Accountant base asset:");
        console.log(address(accountant.base()));
        console.log("Accountant decimals:");
        console.log(accountant.decimals());
        // Access accountantState struct fields - commented out as they return a tuple
        // console.log("Platform Fee:", accountant.accountantState().platformFee);
    }
    
    function _testSystemIntegration(
        BoringVault vault,
        ManagerWithMerkleVerification manager,
        TellerWithMultiAssetSupport teller,
        AccountantWithRateProviders accountant
    ) internal view {
        console.log("\n--- SYSTEM INTEGRATION ---");
        console.log("Vault -> Manager Authority:");
        console.log(address(vault.authority()) == address(manager));
        console.log("Teller -> Accountant:");
        console.log(address(teller.accountant()) == address(accountant));
        // console.log("Accountant -> Vault:");
        // console.log(accountant.vault() == address(vault)); // Function may not exist
        console.log("Manager -> Vault:");
        console.log(address(manager.vault()) == address(vault));
    }
}
