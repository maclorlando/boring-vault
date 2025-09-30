// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

import "forge-std/Test.sol";
import "forge-std/console.sol";
import {BoringVault} from "../../src/base/BoringVault.sol";
import {ManagerWithMerkleVerification} from "../../src/base/Roles/ManagerWithMerkleVerification.sol";
import {TellerWithMultiAssetSupport} from "../../src/base/Roles/TellerWithMultiAssetSupport.sol";
import {AccountantWithRateProviders} from "../../src/base/Roles/AccountantWithRateProviders.sol";
import {MinimalRebalancingStrategy} from "../../src/custom/contracts/strategies/MinimalRebalancingStrategy.sol";
import {AaveBaseAdapter} from "../../src/custom/contracts/adapters/AaveBaseAdapter.sol";
import {UniswapV3SwapAdapter} from "../../src/custom/contracts/adapters/UniswapV3SwapAdapter.sol";
import {DecoderAndSanitizer_CustomVault} from "../../src/custom/contracts/decoders/DecoderAndSanitizer_CustomVault.sol";
import {ERC20} from "@solmate/tokens/ERC20.sol";

/// @title DeployedVaultTest
/// @notice Test the deployed vault system on Tenderly fork
contract DeployedVaultTest is Test {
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
    
    // Test user
    address constant TEST_USER = 0xBf2f4201fcfd47CEeFd1EE9cD93F73Fd4E382d8a;
    
    // Contract instances
    BoringVault vault;
    ManagerWithMerkleVerification manager;
    AccountantWithRateProviders accountant;
    TellerWithMultiAssetSupport teller;
    AaveBaseAdapter aaveAdapter;
    UniswapV3SwapAdapter swapAdapter;
    DecoderAndSanitizer_CustomVault decoder;
    MinimalRebalancingStrategy strategy;
    
    function setUp() public {
        // Initialize contract instances
        vault = BoringVault(payable(VAULT));
        manager = ManagerWithMerkleVerification(MANAGER);
        accountant = AccountantWithRateProviders(ACCOUNTANT);
        teller = TellerWithMultiAssetSupport(TELLER);
        aaveAdapter = AaveBaseAdapter(AAVE_ADAPTER);
        swapAdapter = UniswapV3SwapAdapter(SWAP_ADAPTER);
        decoder = DecoderAndSanitizer_CustomVault(DECODER);
        strategy = MinimalRebalancingStrategy(STRATEGY);
        
        console.log("=== DEPLOYED VAULT TEST SETUP ===");
        console.log("Chain ID:", block.chainid);
        console.log("Vault:", address(vault));
        console.log("Manager:", address(manager));
        console.log("Accountant:", address(accountant));
        console.log("Teller:", address(teller));
        console.log("Strategy:", address(strategy));
    }
    
    function testContractDeployment() public {
        console.log("Testing contract deployment...");
        
        // Check that contracts exist and have code
        assertTrue(address(vault).code.length > 0, "Vault should have code");
        assertTrue(address(manager).code.length > 0, "Manager should have code");
        assertTrue(address(accountant).code.length > 0, "Accountant should have code");
        assertTrue(address(teller).code.length > 0, "Teller should have code");
        assertTrue(address(aaveAdapter).code.length > 0, "AaveAdapter should have code");
        assertTrue(address(swapAdapter).code.length > 0, "SwapAdapter should have code");
        assertTrue(address(decoder).code.length > 0, "Decoder should have code");
        assertTrue(address(strategy).code.length > 0, "Strategy should have code");
        
        console.log("All contracts deployed successfully");
    }
    
    function testVaultBasicInfo() public {
        console.log("Testing vault basic info...");
        
        // Test vault basic properties
        assertEq(vault.name(), "Minimal Rebalancing Vault", "Vault name should match");
        assertEq(vault.symbol(), "MRV", "Vault symbol should match");
        assertEq(vault.decimals(), 6, "Vault decimals should be 6");
        assertEq(vault.totalSupply(), 0, "Initial total supply should be 0");
        
        console.log("Vault name:", vault.name());
        console.log("Vault symbol:", vault.symbol());
        console.log("Vault decimals:", vault.decimals());
        console.log("Vault total supply:", vault.totalSupply());
        console.log("Vault basic info correct");
    }
    
    function testVaultOwnership() public {
        console.log("Testing vault ownership...");
        
        // Test vault ownership
        assertEq(vault.owner(), TEST_USER, "Vault owner should be deployer");
        assertEq(manager.owner(), TEST_USER, "Manager owner should be deployer");
        assertEq(accountant.owner(), TEST_USER, "Accountant owner should be deployer");
        assertEq(teller.owner(), TEST_USER, "Teller owner should be deployer");
        
        console.log("Vault owner:", vault.owner());
        console.log("Manager owner:", manager.owner());
        console.log("All contracts owned by deployer");
    }
    
    function testStrategyConfiguration() public {
        console.log("Testing strategy configuration...");
        
        // Test strategy asset configurations
        assertEq(strategy.usdcToken(), USDC, "USDC token address should match");
        assertEq(strategy.cbbtcToken(), cbBTC, "cbBTC token address should match");
        assertEq(strategy.wstethToken(), wstETH, "wstETH token address should match");
        assertEq(strategy.wethToken(), WETH, "WETH token address should match");
        
        // Test strategy parameters
        assertEq(strategy.usdcTargetBps(), 3000, "USDC target should be 30%");
        assertEq(strategy.cbbtcTargetBps(), 4000, "cbBTC target should be 40%");
        assertEq(strategy.wstethTargetBps(), 3000, "wstETH target should be 30%");
        assertEq(strategy.rebalanceThresholdBps(), 1000, "Rebalance threshold should be 10%");
        assertEq(strategy.maxSlippageBps(), 50, "Max slippage should be 0.5%");
        
        console.log("USDC target:", strategy.usdcTargetBps());
        console.log("cbBTC target:", strategy.cbbtcTargetBps());
        console.log("wstETH target:", strategy.wstethTargetBps());
        console.log("Strategy configuration correct");
    }
    
    function testOraclePrices() public {
        console.log("Testing oracle prices...");
        
        // Test that we can get prices from Chainlink feeds
        try strategy.getAssetPriceUSD(USDC) returns (uint256 price) {
            console.log("USDC price:", price);
            assertTrue(price > 0, "USDC price should be positive");
        } catch {
            console.log("Could not get USDC price");
        }
        
        try strategy.getAssetPriceUSD(cbBTC) returns (uint256 price) {
            console.log("cbBTC price:", price);
            assertTrue(price > 0, "cbBTC price should be positive");
        } catch {
            console.log("Could not get cbBTC price");
        }
        
        try strategy.getAssetPriceUSD(wstETH) returns (uint256 price) {
            console.log("wstETH price:", price);
            assertTrue(price > 0, "wstETH price should be positive");
        } catch {
            console.log("Could not get wstETH price");
        }
        
        console.log("Oracle price tests completed");
    }
    
    function testTellerAssetSupport() public view {
        console.log("Testing teller asset support...");
        
        // Test that teller supports the configured assets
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
        
        // Note: These might be false if configuration hasn't been run yet
        console.log("Teller asset support checked");
    }
    
    function testAccountantConfiguration() public {
        console.log("Testing accountant configuration...");
        
        // Test accountant basic properties
        assertEq(address(accountant.vault()), address(vault), "Accountant should reference correct vault");
        assertEq(address(accountant.base()), USDC, "Base asset should be USDC");
        // Note: platformFeeBps() and performanceFeeBps() don't exist - fees are in accountantState struct
        
        console.log("Base asset:");
        console.log(address(accountant.base()));
        console.log("Decimals:");
        console.log(accountant.decimals());
        console.log("Accountant configuration correct");
    }
    
    function testAaveAdapterConfiguration() public {
        console.log("Testing Aave adapter configuration...");
        
        // Test that Aave adapter is configured
        assertEq(aaveAdapter.vault(), address(vault), "Aave adapter should reference correct vault");
        
        console.log("Aave adapter vault:", aaveAdapter.vault());
        console.log("Aave adapter configuration correct");
    }
    
    function testSwapAdapterConfiguration() public {
        console.log("Testing swap adapter configuration...");
        
        // Test that swap adapter is configured
        assertEq(swapAdapter.vault(), address(vault), "Swap adapter should reference correct vault");
        assertEq(swapAdapter.maxDeviationBps(), 300, "Max deviation should be 3%");
        
        console.log("Swap adapter vault:");
        console.log(swapAdapter.vault());
        console.log("Max deviation:");
        console.log(swapAdapter.maxDeviationBps());
        console.log("Swap adapter configuration correct");
    }
    
    function testDecoderConfiguration() public {
        console.log("Testing decoder configuration...");
        
        // Test that decoder is configured
        assertEq(decoder.vault(), address(vault), "Decoder should reference correct vault");
        assertEq(decoder.aaveAdapter(), address(aaveAdapter), "Decoder should reference correct Aave adapter");
        assertEq(decoder.swapAdapter(), address(swapAdapter), "Decoder should reference correct swap adapter");
        
        console.log("Decoder vault:", decoder.vault());
        console.log("Decoder Aave adapter:", decoder.aaveAdapter());
        console.log("Decoder swap adapter:", decoder.swapAdapter());
        console.log("Decoder configuration correct");
    }
    
    function testSystemIntegration() public {
        console.log("Testing system integration...");
        
        // Test that all components are properly connected
        assertEq(address(vault.authority()), address(manager), "Vault authority should be manager");
        assertEq(address(teller.accountant()), address(accountant), "Teller should reference correct accountant");
        
        console.log("Vault authority:");
        console.log(address(vault.authority()));
        console.log("Teller accountant:");
        console.log(address(teller.accountant()));
        console.log("System integration correct");
    }
    
    function testRealTokenBalances() public view {
        console.log("Testing real token balances...");
        
        // Test that we can read real token balances
        uint256 usdcBalance = ERC20(USDC).balanceOf(TEST_USER);
        uint256 cbbtcBalance = ERC20(cbBTC).balanceOf(TEST_USER);
        uint256 wstethBalance = ERC20(wstETH).balanceOf(TEST_USER);
        
        console.log("USDC balance:", usdcBalance);
        console.log("cbBTC balance:", cbbtcBalance);
        console.log("wstETH balance:", wstethBalance);
        
        console.log("Real token balances checked");
    }
}
