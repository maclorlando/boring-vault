// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IAtomicQueue {
    function updateAtomicRequest(
        address offer,
        uint256 offerAmount,
        address want,
        uint256 atomicPrice,
        uint256 deadline,
        address receiver
    ) external;

    function isAtomicRequestValid(
        address requester,
        address offer,
        uint256 offerAmount,
        address want,
        uint256 atomicPrice,
        uint256 deadline,
        address receiver
    ) external view returns (bool);
}
