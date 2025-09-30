// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

import {IUniswapV3Router} from "../interfaces/IUniswapV3Router.sol";
import {IChainlinkAggregator} from "../interfaces/IChainlinkAggregator.sol";

/// @title UniswapV3SwapAdapter (oracle-guarded)
/// @dev Off-chain planner must set tight minOut; adapter enforces oracle-consistent lower bound.
contract UniswapV3SwapAdapter {
    address public immutable vault; // BoringVault
    IUniswapV3Router public immutable router;

    mapping(bytes32 => address) public chainlinkFeed; // keccak256(abi.encode(tokenIn, tokenOut)) -> feed
    uint256 public maxDeviationBps; // e.g., 300 = 3%

    error NotVault();
    error OracleStale();
    error NoFeed();
    error ZeroAmount();

    constructor(address _vault, address _router, uint256 _maxDeviationBps) {
        require(_vault != address(0) && _router != address(0), "bad-init");
        vault = _vault;
        router = IUniswapV3Router(_router);
        maxDeviationBps = _maxDeviationBps;
    }

    modifier onlyVault() {
        if (msg.sender != vault) revert NotVault();
        _;
    }

    function setFeed(address tokenIn, address tokenOut, address feed) external {
        chainlinkFeed[keccak256(abi.encode(tokenIn, tokenOut))] = feed;
    }

    /// @param boundPrice 1e18 tokenOut per tokenIn from oracle
    function exactInputSingleGuarded(
        IUniswapV3Router.ExactInputSingleParams calldata params,
        uint256 boundPrice,
        uint256 boundUpdatedAtMaxAge
    ) external onlyVault returns (uint256 out) {
        if (params.amountIn == 0) revert ZeroAmount();
        address feed = chainlinkFeed[keccak256(abi.encode(params.tokenIn, params.tokenOut))];
        if (feed == address(0)) revert NoFeed();

        (, int256 ans,, uint256 updatedAt,) = IChainlinkAggregator(feed).latestRoundData();
        require(ans > 0, "bad-oracle");
        if (block.timestamp - updatedAt > boundUpdatedAtMaxAge) revert OracleStale();

        uint256 minOutFromOracle = (params.amountIn * boundPrice) / 1e18;
        uint256 minOutBound = (minOutFromOracle * (10_000 - maxDeviationBps)) / 10_000;
        require(params.amountOutMinimum >= minOutBound, "minOut<bound");

        out = router.exactInputSingle(params);
    }

    function exactInputGuarded(
        IUniswapV3Router.ExactInputParams calldata params,
        address tokenIn,
        address tokenOut,
        uint256 boundPrice,
        uint256 boundUpdatedAtMaxAge
    ) external onlyVault returns (uint256 out) {
        if (params.amountIn == 0) revert ZeroAmount();
        address feed = chainlinkFeed[keccak256(abi.encode(tokenIn, tokenOut))];
        if (feed == address(0)) revert NoFeed();

        (, int256 ans,, uint256 updatedAt,) = IChainlinkAggregator(feed).latestRoundData();
        require(ans > 0, "bad-oracle");
        if (block.timestamp - updatedAt > boundUpdatedAtMaxAge) revert OracleStale();

        uint256 minOutFromOracle = (params.amountIn * boundPrice) / 1e18;
        uint256 minOutBound = (minOutFromOracle * (10_000 - maxDeviationBps)) / 10_000;
        require(params.amountOutMinimum >= minOutBound, "minOut<bound");

        out = router.exactInput(params);
    }
}
