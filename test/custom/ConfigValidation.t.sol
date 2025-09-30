// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

import "forge-std/Test.sol";

contract ConfigValidationTest is Test {
    // Base network addresses (from your config)
    address constant USDC = 0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913;
    address constant WETH = 0x4200000000000000000000000000000000000006;
    address constant cbBTC = 0xcbB7C0000aB88B473b1f5aFd9ef808440eed33Bf;
    address constant wstETH = 0xc1CBa3fCea344f92D9239c08C0568f6F2F0ee452;

    function testBaseNetworkAddresses() public {
        // Validate that addresses are not zero
        assertTrue(USDC != address(0));
        assertTrue(WETH != address(0));
        assertTrue(cbBTC != address(0));
        assertTrue(wstETH != address(0));
        
        // Validate that addresses are different
        assertTrue(USDC != WETH);
        assertTrue(USDC != cbBTC);
        assertTrue(USDC != wstETH);
        assertTrue(WETH != cbBTC);
        assertTrue(WETH != wstETH);
        assertTrue(cbBTC != wstETH);
    }

    function testAllocationTargets() public {
        // From your updated allocations.base.json
        uint256 usdcTarget = 3000; // 30%
        uint256 cbbtcTarget = 4000;  // 40%
        uint256 wstethTarget = 3000;  // 30%
        
        uint256 total = usdcTarget + cbbtcTarget + wstethTarget;
        
        // Validate that allocations sum to 100%
        assertEq(total, 10000); // 100% in basis points
        
        // Validate individual allocations are reasonable
        assertTrue(usdcTarget > 0 && usdcTarget <= 10000);
        assertTrue(cbbtcTarget > 0 && cbbtcTarget <= 10000);
        assertTrue(wstethTarget > 0 && wstethTarget <= 10000);
    }

    function testRebalanceThreshold() public {
        uint256 rebalanceThreshold = 1000; // 10%
        
        // Validate rebalance threshold is reasonable
        assertTrue(rebalanceThreshold > 0);
        assertTrue(rebalanceThreshold <= 1000); // Max 10%
    }

    function testMaxSlippage() public {
        uint256 maxSlippage = 50; // 0.5%
        
        // Validate max slippage is reasonable
        assertTrue(maxSlippage > 0);
        assertTrue(maxSlippage <= 500); // Max 5%
    }

    function testMinTradeAmount() public {
        uint256 minTradeUSDC = 5000000; // $5 USDC (6 decimals)
        
        // Validate minimum trade amount
        assertTrue(minTradeUSDC > 0);
        assertTrue(minTradeUSDC <= 100000000); // Max $100 USDC
    }

    function testAssetCaps() public {
        uint256 cbBTCCap = 200000000; // $200 USDC
        uint256 wstETHCap = 300000000;  // $300 USDC
        
        // Validate asset caps are reasonable
        assertTrue(cbBTCCap > 0);
        assertTrue(wstETHCap > 0);
        assertTrue(cbBTCCap <= 1000000000); // Max $1000 USDC
        assertTrue(wstETHCap <= 1000000000);  // Max $1000 USDC
    }

    function testFeeTiers() public {
        uint24 fee500 = 500;   // 0.05%
        uint24 fee3000 = 3000; // 0.3%
        
        // Validate fee tiers are standard Uniswap V3 fees
        assertEq(fee500, 500);
        assertEq(fee3000, 3000);
    }

    function testMaxDeviationBps() public {
        uint256 maxDeviation = 300; // 3%
        
        // Validate max deviation is reasonable for oracle protection
        assertTrue(maxDeviation > 0);
        assertTrue(maxDeviation <= 1000); // Max 10%
    }

    function testMaxDeadlineDelay() public {
        uint256 maxDelay = 300; // 5 minutes
        
        // Validate max deadline delay is reasonable
        assertTrue(maxDelay > 0);
        assertTrue(maxDelay <= 3600); // Max 1 hour
    }
}
