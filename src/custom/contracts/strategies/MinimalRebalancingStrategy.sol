// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

import {BoringVault} from "../../../base/BoringVault.sol";
import {AaveBaseAdapter} from "../adapters/AaveBaseAdapter.sol";
import {UniswapV3SwapAdapter} from "../adapters/UniswapV3SwapAdapter.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {IChainlinkAggregator} from "../interfaces/IChainlinkAggregator.sol";

/// @title MinimalRebalancingStrategy
/// @notice Minimal rebalancing strategy with stack-safe design
contract MinimalRebalancingStrategy {
    using SafeERC20 for IERC20;

    // ========================================= STRUCTS =========================================
    
    struct AssetConfig {
        address token;
        address feed;
        uint256 targetBps; // Target allocation in basis points
    }
    
    struct StrategyConfig {
        uint256 rebalanceThresholdBps;
        uint256 maxSlippageBps;
        uint256 minTradeUSDC;
        uint256 oracleStalenessThreshold;
    }

    // ========================================= IMMUTABLES =========================================
    
    BoringVault public immutable vault;
    AaveBaseAdapter public immutable aaveAdapter;
    UniswapV3SwapAdapter public immutable swapAdapter;
    
    // Asset configurations (stored as individual fields to avoid struct immutable issue)
    address public immutable usdcToken;
    address public immutable usdcFeed;
    uint256 public immutable usdcTargetBps;
    
    address public immutable cbbtcToken;
    address public immutable cbbtcFeed;
    uint256 public immutable cbbtcTargetBps;
    
    address public immutable wstethToken;
    address public immutable wstethFeed;
    uint256 public immutable wstethTargetBps;
    
    address public immutable wethToken;
    address public immutable wethFeed;
    uint256 public immutable wethTargetBps;
    
    // Strategy configuration (stored as individual fields)
    uint256 public immutable rebalanceThresholdBps;
    uint256 public immutable maxSlippageBps;
    uint256 public immutable minTradeUSDC;
    uint256 public immutable oracleStalenessThreshold;
    
    // ========================================= STATE =========================================
    
    bool public isPaused = false;
    
    // ========================================= ERRORS =========================================
    
    error NotVault();
    error Paused();
    error InsufficientAmount();
    error InvalidPrice();
    error OracleStale();
    
    // ========================================= MODIFIERS =========================================
    
    modifier onlyVault() {
        if (msg.sender != address(vault)) revert NotVault();
        _;
    }
    
    modifier notPaused() {
        if (isPaused) revert Paused();
        _;
    }
    
    // ========================================= CONSTRUCTOR =========================================
    
    constructor(
        address _vault,
        address _aaveAdapter,
        address _swapAdapter,
        AssetConfig memory _usdcConfig,
        AssetConfig memory _cbbtcConfig,
        AssetConfig memory _wstethConfig,
        AssetConfig memory _wethConfig,
        StrategyConfig memory _config
    ) {
        vault = BoringVault(payable(_vault));
        aaveAdapter = AaveBaseAdapter(_aaveAdapter);
        swapAdapter = UniswapV3SwapAdapter(_swapAdapter);
        
        // Store asset configurations as individual fields
        usdcToken = _usdcConfig.token;
        usdcFeed = _usdcConfig.feed;
        usdcTargetBps = _usdcConfig.targetBps;
        
        cbbtcToken = _cbbtcConfig.token;
        cbbtcFeed = _cbbtcConfig.feed;
        cbbtcTargetBps = _cbbtcConfig.targetBps;
        
        wstethToken = _wstethConfig.token;
        wstethFeed = _wstethConfig.feed;
        wstethTargetBps = _wstethConfig.targetBps;
        
        wethToken = _wethConfig.token;
        wethFeed = _wethConfig.feed;
        wethTargetBps = _wethConfig.targetBps;
        
        // Store strategy configuration as individual fields
        rebalanceThresholdBps = _config.rebalanceThresholdBps;
        maxSlippageBps = _config.maxSlippageBps;
        minTradeUSDC = _config.minTradeUSDC;
        oracleStalenessThreshold = _config.oracleStalenessThreshold;
    }
    
    // ========================================= EXTERNAL FUNCTIONS =========================================
    
    /// @notice Check if rebalancing is needed
    function needsRebalancing() external view returns (bool needsRebalance) {
        (uint256 usdcAlloc, uint256 cbbtcAlloc, uint256 wstethAlloc) = getCurrentAllocations();
        
        uint256 usdcDeviation = _calculateDeviation(usdcAlloc, usdcTargetBps);
        uint256 cbbtcDeviation = _calculateDeviation(cbbtcAlloc, cbbtcTargetBps);
        uint256 wstethDeviation = _calculateDeviation(wstethAlloc, wstethTargetBps);
        
        needsRebalance = usdcDeviation > rebalanceThresholdBps ||
                        cbbtcDeviation > rebalanceThresholdBps ||
                        wstethDeviation > rebalanceThresholdBps;
    }
    
    /// @notice Execute rebalancing if needed
    function checkAndRebalance() external onlyVault notPaused {
        _checkAndRebalance();
    }
    
    /// @notice Get current portfolio allocations
    function getCurrentAllocations() public view returns (
        uint256 usdcAlloc,
        uint256 cbbtcAlloc,
        uint256 wstethAlloc
    ) {
        uint256 totalValue = getTotalPortfolioValue();
        if (totalValue == 0) return (0, 0, 0);
        
        usdcAlloc = (getAssetValue(usdcToken) * 10000) / totalValue;
        cbbtcAlloc = (getAssetValue(cbbtcToken) * 10000) / totalValue;
        wstethAlloc = (getAssetValue(wstethToken) * 10000) / totalValue;
    }
    
    /// @notice Get total portfolio value in USD (8 decimals)
    function getTotalPortfolioValue() public view returns (uint256 totalValue) {
        totalValue = getAssetValue(usdcToken) + 
                    getAssetValue(cbbtcToken) + 
                    getAssetValue(wstethToken);
    }
    
    /// @notice Get asset value in USD (8 decimals)
    function getAssetValue(address asset) public view returns (uint256 value) {
        uint256 balance = IERC20(asset).balanceOf(address(vault));
        uint256 aaveBalance = getAavePosition(asset);
        uint256 totalBalance = balance + aaveBalance;
        
        if (totalBalance == 0) return 0;
        
        uint256 price = getAssetPriceUSD(asset);
        uint8 decimals = _getAssetDecimals(asset);
        
        // Convert to 8 decimals (USD standard)
        if (decimals > 8) {
            value = (totalBalance * price) / (10 ** (decimals - 8));
        } else {
            value = (totalBalance * price * (10 ** (8 - decimals))) / 1e8;
        }
    }
    
    /// @notice Get Aave position for an asset
    function getAavePosition(address /* asset */) public pure returns (uint256 balance) {
        // Placeholder - would query Aave for the lent balance
        // For now, return 0 as we don't have Aave integration in this minimal version
        return 0;
    }
    
    /// @notice Get asset price in USD (8 decimals)
    function getAssetPriceUSD(address asset) public view returns (uint256 price) {
        if (asset == usdcToken) {
            return 1e8; // USDC is always $1
        } else if (asset == cbbtcToken) {
            return getChainlinkPrice(cbbtcFeed);
        } else if (asset == wstethToken) {
            return getChainlinkPrice(wstethFeed);
        } else if (asset == wethToken) {
            return getChainlinkPrice(wethFeed);
        } else {
            revert InvalidPrice();
        }
    }
    
    /// @notice Get Chainlink price
    function getChainlinkPrice(address feed) public view returns (uint256 price) {
        IChainlinkAggregator aggregator = IChainlinkAggregator(feed);
        
        (, int256 answer, , uint256 updatedAt, ) = aggregator.latestRoundData();
        
        // Check for stale data
        if (block.timestamp - updatedAt > oracleStalenessThreshold) {
            revert OracleStale();
        }
        
        // Check for invalid price
        if (answer <= 0) {
            revert InvalidPrice();
        }
        
        price = uint256(answer);
    }
    
    // ========================================= AAVE INTEGRATION =========================================
    
    /// @notice Supply asset to Aave
    function depositToAave(address asset, uint256 amount) external onlyVault notPaused {
        _supplyToAave(asset, amount);
    }
    
    /// @notice Withdraw asset from Aave
    function withdrawFromAave(address asset, uint256 amount) external onlyVault notPaused {
        _withdrawFromAave(asset, amount);
    }
    
    // ========================================= EMERGENCY FUNCTIONS =========================================
    
    /// @notice Pause strategy operations
    function pause() external onlyVault {
        isPaused = true;
    }
    
    /// @notice Unpause strategy operations
    function unpause() external onlyVault {
        isPaused = false;
    }
    
    // ========================================= INTERNAL FUNCTIONS =========================================
    
    function _checkAndRebalance() internal {
        bool needsRebalance = this.needsRebalancing();
        
        if (needsRebalance) {
            _executeRebalancing();
        }
    }
    
    function _executeRebalancing() internal {
        // Placeholder for rebalancing logic
        // This would implement the actual rebalancing trades
    }
    
    function _supplyToAave(address asset, uint256 amount) internal {
        if (amount == 0) revert InsufficientAmount();
        IERC20(asset).approve(address(aaveAdapter), amount);
        aaveAdapter.supply(asset, amount, address(vault));
    }
    
    function _withdrawFromAave(address asset, uint256 amount) internal {
        if (amount == 0) revert InsufficientAmount();
        aaveAdapter.withdraw(asset, amount, address(vault));
    }
    
    function _calculateDeviation(uint256 current, uint256 target) internal pure returns (uint256) {
        return current > target ? current - target : target - current;
    }
    
    function _getAssetDecimals(address asset) internal view returns (uint8) {
        if (asset == usdcToken) return 6;  // USDC
        if (asset == cbbtcToken) return 8; // cbBTC
        if (asset == wstethToken) return 18; // wstETH
        if (asset == wethToken) return 18; // WETH
        return 18; // Default
    }
}
