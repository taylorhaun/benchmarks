// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IMultiAssetVault} from "./interfaces/IMultiAssetVault.sol";

/// @title MultiAssetVault
/// @notice A vault that accepts multiple ERC-20 tokens. Each token has its own
///         share pool. Yield accrues by sending tokens directly to the vault.
contract MultiAssetVault is IMultiAssetVault {
    address public admin;

    mapping(address => bool) public registered;
    mapping(address => uint256) public totalSharesFor;
    mapping(address => mapping(address => uint256)) public shareBalance;

    error NotRegistered();
    error AlreadyRegistered();
    error OnlyAdmin();
    error ZeroAmount();

    constructor() {
        admin = msg.sender;
    }

    /// @inheritdoc IMultiAssetVault
    function registerAsset(address token) external {
        if (msg.sender != admin) revert OnlyAdmin();
        if (registered[token]) revert AlreadyRegistered();
        registered[token] = true;
        emit AssetRegistered(token);
    }

    /// @inheritdoc IMultiAssetVault
    function totalAssetsFor(address token) public view returns (uint256) {
        return IERC20(token).balanceOf(address(this));
    }

    /// @inheritdoc IMultiAssetVault
    /// @dev Shares are computed from the raw token amount relative to total holdings.
    function deposit(address token, uint256 amount) external returns (uint256 shares) {
        if (!registered[token]) revert NotRegistered();
        if (amount == 0) revert ZeroAmount();

        uint256 supply = totalSharesFor[token];
        uint256 assets = totalAssetsFor(token);

        shares = supply == 0 ? amount : amount * supply / assets;

        IERC20(token).transferFrom(msg.sender, address(this), amount);
        shareBalance[msg.sender][token] += shares;
        totalSharesFor[token] += shares;
        emit Deposit(msg.sender, token, amount, shares);
    }

    /// @inheritdoc IMultiAssetVault
    function withdraw(address token, uint256 shares) external returns (uint256 amount) {
        if (!registered[token]) revert NotRegistered();
        if (shares == 0) revert ZeroAmount();
        if (shares > shareBalance[msg.sender][token]) revert ZeroAmount();

        amount = shares * totalAssetsFor(token) / totalSharesFor[token];
        shareBalance[msg.sender][token] -= shares;
        totalSharesFor[token] -= shares;
        IERC20(token).transfer(msg.sender, amount);
        emit Withdraw(msg.sender, token, shares, amount);
    }
}

interface IERC20 {
    function balanceOf(address) external view returns (uint256);
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
    function decimals() external view returns (uint8);
}
