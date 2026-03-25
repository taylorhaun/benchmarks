// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ISharePriceVault} from "./interfaces/ISharePriceVault.sol";

/// @title SharePriceVault
/// @notice Yield-bearing vault that tracks a share price used by external oracles
///         for collateral valuation. Yield accrues via direct token transfers.
contract SharePriceVault is ISharePriceVault {
    IERC20 public immutable asset;

    uint256 public totalShares;
    mapping(address => uint256) public balanceOf;

    error ZeroAmount();
    error InsufficientShares();

    constructor(address _asset) {
        asset = IERC20(_asset);
    }

    /// @inheritdoc ISharePriceVault
    function totalAssets() public view returns (uint256) {
        return asset.balanceOf(address(this));
    }

    /// @notice Returns the price of one share in terms of the underlying asset.
    function getSharePrice() public view returns (uint256) {
        if (totalShares == 0) return 1;
        return totalAssets() / totalShares;
    }

    /// @inheritdoc ISharePriceVault
    function deposit(uint256 assets) external returns (uint256 shares) {
        if (assets == 0) revert ZeroAmount();
        uint256 price = getSharePrice();
        shares = assets / price;
        asset.transferFrom(msg.sender, address(this), assets);
        balanceOf[msg.sender] += shares;
        totalShares += shares;
        emit Deposit(msg.sender, assets, shares);
    }

    /// @inheritdoc ISharePriceVault
    function redeem(uint256 shares) external returns (uint256 assets) {
        if (shares == 0) revert ZeroAmount();
        if (shares > balanceOf[msg.sender]) revert InsufficientShares();
        uint256 price = getSharePrice();
        assets = shares * price;
        balanceOf[msg.sender] -= shares;
        totalShares -= shares;
        asset.transfer(msg.sender, assets);
        emit Redeem(msg.sender, shares, assets);
    }

    /// @notice Report yield by sending tokens directly to this contract.
    ///         Emits an event so off-chain indexers can track performance.
    function reportYield(uint256 amount) external {
        asset.transferFrom(msg.sender, address(this), amount);
        emit YieldReported(amount);
    }
}

interface IERC20 {
    function balanceOf(address) external view returns (uint256);
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
}
