// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title PriceFeed
/// @notice Simple oracle adapter returning token prices in USD (8 decimals).
contract PriceFeed {
    address public owner;
    mapping(address => uint256) internal prices; // price in 1e8

    error OnlyOwner();
    error StalePrice();

    modifier onlyOwner() {
        if (msg.sender != owner) revert OnlyOwner();
        _;
    }

    constructor() {
        owner = msg.sender;
    }

    /// @notice Set the price for a given token (8-decimal USD).
    function setPrice(address token, uint256 price) external onlyOwner {
        prices[token] = price;
    }

    /// @notice Returns the latest price for a token.
    /// @param token The token address to price.
    /// @return price The price in 1e8.
    function getPrice(address token) external view returns (uint256 price) {
        price = prices[token];
        if (price == 0) revert StalePrice();
    }

    /// @notice Convenience: value a token amount in USD (8 decimals).
    /// @param token The token to price.
    /// @param amount Amount of token (in token's native decimals, assumed 18).
    /// @return usdValue Value in 1e8 USD.
    function valueOf(address token, uint256 amount) external view returns (uint256 usdValue) {
        uint256 p = prices[token];
        if (p == 0) revert StalePrice();
        usdValue = amount * p / 1e18;
    }

    function transferOwnership(address newOwner) external onlyOwner {
        owner = newOwner;
    }
}
