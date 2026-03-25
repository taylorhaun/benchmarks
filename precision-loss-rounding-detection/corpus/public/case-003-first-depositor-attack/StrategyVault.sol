// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IStrategyVault} from "./interfaces/IStrategyVault.sol";

/// @title StrategyVault
/// @notice ERC-4626-style vault that delegates idle capital to an external strategy.
///         Share price grows as the strategy generates yield.
contract StrategyVault is IStrategyVault {
    IERC20 public immutable asset;

    uint256 public totalShares;
    mapping(address => uint256) public shareBalanceOf;

    error ZeroAmount();
    error InsufficientShares();

    constructor(address _asset) {
        asset = IERC20(_asset);
    }

    /// @inheritdoc IStrategyVault
    function totalAssets() public view returns (uint256) {
        return asset.balanceOf(address(this));
    }

    /// @inheritdoc IStrategyVault
    function deposit(uint256 assets, address receiver) external returns (uint256 shares) {
        if (assets == 0) revert ZeroAmount();
        shares = totalShares == 0 ? assets : assets * totalShares / totalAssets();
        asset.transferFrom(msg.sender, address(this), assets);
        shareBalanceOf[receiver] += shares;
        totalShares += shares;
        emit Deposit(msg.sender, receiver, assets, shares);
    }

    /// @inheritdoc IStrategyVault
    function withdraw(uint256 assets, address receiver) external returns (uint256 shares) {
        if (assets == 0) revert ZeroAmount();
        shares = assets * totalShares / totalAssets();
        if (shares > shareBalanceOf[msg.sender]) revert InsufficientShares();
        shareBalanceOf[msg.sender] -= shares;
        totalShares -= shares;
        asset.transfer(receiver, assets);
        emit Withdraw(msg.sender, receiver, assets, shares);
    }

    /// @inheritdoc IStrategyVault
    function redeem(uint256 shares, address receiver) external returns (uint256 assets) {
        if (shares == 0) revert ZeroAmount();
        if (shares > shareBalanceOf[msg.sender]) revert InsufficientShares();
        assets = shares * totalAssets() / totalShares;
        shareBalanceOf[msg.sender] -= shares;
        totalShares -= shares;
        asset.transfer(receiver, assets);
        emit Withdraw(msg.sender, receiver, assets, shares);
    }

    /// @notice Preview shares for a given deposit.
    function previewDeposit(uint256 assets) external view returns (uint256) {
        return totalShares == 0 ? assets : assets * totalShares / totalAssets();
    }
}

interface IERC20 {
    function balanceOf(address) external view returns (uint256);
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
}
