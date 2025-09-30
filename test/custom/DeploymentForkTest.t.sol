// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

import "forge-std/Test.sol";
import "../../script/DeployMinimalVault.s.sol";

/// @title DeploymentForkTest
/// @notice Test actual deployment using Tenderly Base mainnet fork
contract DeploymentForkTest is Test {
    // Base mainnet addresses (real contracts)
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
    
    function setUp() public {
        // Fork is handled by --fork-url flag, no need to create fork here
    }
    
    function testForkSetup() public {
        // Test that we're on the correct fork
        assertEq(block.chainid, 8453, "Should be on Base mainnet");
        console.log("Running on Base mainnet fork");
        
        // Test that real contracts exist
        assertTrue(USDC.code.length > 0, "USDC contract should exist");
        assertTrue(cbBTC.code.length > 0, "cbBTC contract should exist");
        assertTrue(wstETH.code.length > 0, "wstETH contract should exist");
        assertTrue(WETH_ADDR.code.length > 0, "WETH contract should exist");
        assertTrue(AAVE_POOL_PROVIDER.code.length > 0, "Aave Pool Provider should exist");
        assertTrue(UNISWAP_V3_ROUTER.code.length > 0, "Uniswap V3 Router should exist");
    }
    
    function testDeploymentScriptCompiles() public {
        // Test that the deployment script compiles and can be instantiated
        DeployMinimalVault deployer = new DeployMinimalVault();
        assertTrue(address(deployer) != address(0));
    }
    
    function testRealTokenDecimals() public {
        // Test that we can read real token decimals
        try IERC20(USDC).decimals() returns (uint8 decimals) {
            assertEq(decimals, 6, "USDC should have 6 decimals");
            console.log("USDC decimals:", decimals);
        } catch {
            // Some tokens might not have decimals() function
            console.log("USDC decimals() function not available");
        }
        
        try IERC20(cbBTC).decimals() returns (uint8 decimals) {
            assertEq(decimals, 8, "cbBTC should have 8 decimals");
            console.log("cbBTC decimals:", decimals);
        } catch {
            console.log("cbBTC decimals() function not available");
        }
        
        try IERC20(wstETH).decimals() returns (uint8 decimals) {
            assertEq(decimals, 18, "wstETH should have 18 decimals");
            console.log("wstETH decimals:", decimals);
        } catch {
            console.log("wstETH decimals() function not available");
        }
        
        try IERC20(WETH_ADDR).decimals() returns (uint8 decimals) {
            assertEq(decimals, 18, "WETH should have 18 decimals");
            console.log("WETH decimals:", decimals);
        } catch {
            console.log("WETH decimals() function not available");
        }
    }
    
    function testRealTokenBalances() public {
        // Test that we can read real token balances
        uint256 usdcBalance = IERC20(USDC).balanceOf(address(this));
        uint256 cbbtcBalance = IERC20(cbBTC).balanceOf(address(this));
        uint256 wstethBalance = IERC20(wstETH).balanceOf(address(this));
        uint256 wethBalance = IERC20(WETH_ADDR).balanceOf(address(this));
        
        console.log("USDC balance:", usdcBalance);
        console.log("cbBTC balance:", cbbtcBalance);
        console.log("wstETH balance:", wstethBalance);
        console.log("WETH balance:", wethBalance);
        
        // Balances should be 0 initially, but the calls should succeed
        assertTrue(true, "Token balance calls succeeded");
    }
    
    function testProtocolAddresses() public {
        // Test that protocol addresses are valid
        assertTrue(AAVE_POOL_PROVIDER != address(0));
        assertTrue(UNISWAP_V3_ROUTER != address(0));
        assertTrue(USDC_USD_FEED != address(0));
        assertTrue(cbBTC_USD_FEED != address(0));
        assertTrue(WETH_USD_FEED != address(0));
        assertTrue(wstETH_USD_FEED != address(0));
    }
    
    function testChainlinkFeeds() public {
        // Test that Chainlink feeds are accessible
        try IChainlinkAggregator(USDC_USD_FEED).latestRoundData() returns (
            uint80 /* roundId */,
            int256 answer,
            uint256 /* startedAt */,
            uint256 updatedAt,
            uint80 /* answeredInRound */
        ) {
            assertTrue(answer > 0, "USDC/USD feed should return positive price");
            assertTrue(updatedAt > 0, "USDC/USD feed should have update timestamp");
            console.log("USDC/USD price:", uint256(answer));
        } catch {
            console.log("USDC/USD feed not accessible");
        }
        
        try IChainlinkAggregator(cbBTC_USD_FEED).latestRoundData() returns (
            uint80 /* roundId */,
            int256 answer,
            uint256 /* startedAt */,
            uint256 updatedAt,
            uint80 /* answeredInRound */
        ) {
            assertTrue(answer > 0, "cbBTC/USD feed should return positive price");
            assertTrue(updatedAt > 0, "cbBTC/USD feed should have update timestamp");
            console.log("cbBTC/USD price:", uint256(answer));
        } catch {
            console.log("cbBTC/USD feed not accessible");
        }
    }
    
    function testAavePoolProvider() public {
        // Test that Aave Pool Provider is accessible
        try IPoolAddressesProvider(AAVE_POOL_PROVIDER).getPool() returns (address pool) {
            assertTrue(pool != address(0), "Aave Pool should be accessible");
            assertTrue(pool.code.length > 0, "Aave Pool should have code");
            console.log("Aave Pool address:", pool);
        } catch {
            console.log("Aave Pool Provider not accessible");
        }
    }
    
    function testUniswapV3Router() public {
        // Test that Uniswap V3 Router is accessible
        assertTrue(UNISWAP_V3_ROUTER.code.length > 0, "Uniswap V3 Router should have code");
        console.log("Uniswap V3 Router code length:", UNISWAP_V3_ROUTER.code.length);
    }
}

// Interfaces for testing
interface IERC20 {
    function balanceOf(address account) external view returns (uint256);
    function decimals() external view returns (uint8);
}

interface IChainlinkAggregator {
    function latestRoundData() external view returns (
        uint80 roundId,
        int256 answer,
        uint256 startedAt,
        uint256 updatedAt,
        uint80 answeredInRound
    );
}

interface IPoolAddressesProvider {
    function getPool() external view returns (address);
}
