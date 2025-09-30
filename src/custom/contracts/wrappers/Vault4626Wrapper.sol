// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ITeller} from "../interfaces/ITeller.sol";
import {IAccountant} from "../interfaces/IAccountant.sol";
import {IAtomicQueue} from "../interfaces/IAtomicQueue.sol";

interface IERC20Minimal {
    function totalSupply() external view returns (uint256);
    function balanceOf(address) external view returns (uint256);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256) external returns (bool);
    function transferFrom(address,address,uint256) external returns (bool);
    function transfer(address,address,uint256) external returns (bool);
    function decimals() external view returns (uint8);
}

/// @notice Thin 4626-shaped facade. Redeem is async and opens an Atomic Queue request.
contract Vault4626Wrapper {
    IERC20Minimal public immutable assetToken;   // USDC
    IERC20Minimal public immutable shareToken;   // Vault shares (ERC20)
    ITeller       public immutable teller;
    IAccountant   public immutable accountant;
    IAtomicQueue  public immutable atomicQueue;

    address public immutable quoteAsset;         // USDC
    uint256 public immutable defaultDiscountBps; // e.g., 25 (0.25%)

    constructor(
        address _asset,
        address _share,
        address _teller,
        address _accountant,
        address _atomicQueue,
        address _quoteAsset,
        uint256 _defaultDiscountBps
    ) {
        assetToken = IERC20Minimal(_asset);
        shareToken = IERC20Minimal(_share);
        teller = ITeller(_teller);
        accountant = IAccountant(_accountant);
        atomicQueue = IAtomicQueue(_atomicQueue);
        quoteAsset = _quoteAsset;
        defaultDiscountBps = _defaultDiscountBps;
    }

    function asset() external view returns (address) { return address(assetToken); }

    function totalAssets() public view returns (uint256) {
        return (shareToken.totalSupply() * accountant.exchangeRate()) / 1e18;
    }

    /// @notice Pull assets from msg.sender and deposit via Teller, enforcing minimumMint.
    function deposit(uint256 assets, address receiver) external returns (uint256) {
        require(assetToken.transferFrom(msg.sender, address(this), assets), "transferFrom");
        uint256 rate = accountant.exchangeRate(); // assets per share, 1e18
        require(rate > 0, "rate=0");
        uint256 sharesPreview = (assets * 1e18) / rate;
        uint256 minimumMint = (sharesPreview * 9990) / 10_000; // 10 bps slack

        if (assetToken.allowance(address(this), address(teller)) < assets) {
            require(assetToken.approve(address(teller), type(uint256).max), "approve");
        }
        teller.deposit(address(assetToken), assets, minimumMint, receiver);
        return 0;
    }

    /// @notice Open an Atomic Queue request to redeem shares for USDC.
    function redeem(uint256 shares, address receiver, address /*owner*/) external returns (uint256) {
        uint256 price = accountant.getRateInQuoteSafe(quoteAsset);
        uint256 discounted = (price * (10_000 - defaultDiscountBps)) / 10_000;
        uint256 deadline = block.timestamp + 3 days;

        atomicQueue.updateAtomicRequest(
            address(shareToken),
            shares,
            quoteAsset,
            discounted,
            deadline,
            receiver
        );
        return 0;
    }

    function redeemWithCustomQuote(
        uint256 shares,
        address receiver,
        uint256 discountBps,
        uint256 deadline
    ) external {
        uint256 price = accountant.getRateInQuoteSafe(quoteAsset);
        uint256 discounted = (price * (10_000 - discountBps)) / 10_000;
        atomicQueue.updateAtomicRequest(
            address(shareToken),
            shares,
            quoteAsset,
            discounted,
            deadline,
            receiver
        );
    }
}
