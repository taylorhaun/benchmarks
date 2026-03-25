// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title AssetOracle
/// @notice Provides USD price feeds for registered assets. All prices are
///         returned in 18-decimal precision regardless of the underlying
///         token's decimals.
contract AssetOracle {
    address public admin;

    struct PriceData {
        uint256 price;        // USD price in 1e18
        uint256 updatedAt;
    }

    mapping(address => PriceData) public prices;
    mapping(address => uint8) public assetDecimals;

    event PriceUpdated(address indexed token, uint256 price, uint256 timestamp);
    event AssetConfigured(address indexed token, uint8 decimals);

    error OnlyAdmin();
    error StalePrice();
    error AssetNotConfigured();

    uint256 public constant STALENESS_THRESHOLD = 1 hours;

    constructor() {
        admin = msg.sender;
    }

    /// @notice Set or update the price for a given asset.
    /// @param token  The token address
    /// @param price  The USD price in 1e18 precision
    function setPrice(address token, uint256 price) external {
        if (msg.sender != admin) revert OnlyAdmin();
        prices[token] = PriceData(price, block.timestamp);
        emit PriceUpdated(token, price, block.timestamp);
    }

    /// @notice Register an asset with its on-chain decimal configuration.
    function configureAsset(address token, uint8 decimals) external {
        if (msg.sender != admin) revert OnlyAdmin();
        assetDecimals[token] = decimals;
        emit AssetConfigured(token, decimals);
    }

    /// @notice Get the latest price for a token in 1e18 precision.
    function getPrice(address token) external view returns (uint256) {
        PriceData memory data = prices[token];
        if (data.updatedAt == 0) revert AssetNotConfigured();
        if (block.timestamp - data.updatedAt > STALENESS_THRESHOLD) revert StalePrice();
        return data.price;
    }

    /// @notice Get the decimal count for a registered asset.
    function getDecimals(address token) external view returns (uint8) {
        return assetDecimals[token];
    }

    /// @notice Compute the USD value of a raw token amount, normalized to 18 decimals.
    function valueOf(address token, uint256 rawAmount) external view returns (uint256) {
        PriceData memory data = prices[token];
        if (data.updatedAt == 0) revert AssetNotConfigured();
        uint8 dec = assetDecimals[token];
        uint256 normalized = rawAmount * 10 ** (18 - dec);
        return normalized * data.price / 1e18;
    }
}
