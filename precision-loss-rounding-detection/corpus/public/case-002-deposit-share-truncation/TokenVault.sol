// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ITokenVault} from "./interfaces/ITokenVault.sol";

/// @title TokenVault
/// @notice Tokenised vault that issues shares proportional to the deposited asset.
///         Yield accrues by sending tokens directly to the vault.
contract TokenVault is ITokenVault {
    IERC20 public immutable token;

    uint256 public totalSupply;
    mapping(address => uint256) public shareBalance;

    error ZeroDeposit();
    error InsufficientBalance();

    constructor(address _token) {
        token = IERC20(_token);
    }

    /// @inheritdoc ITokenVault
    function totalAssets() public view returns (uint256) {
        return token.balanceOf(address(this));
    }

    /// @notice Preview how many shares a deposit would receive.
    function previewDeposit(uint256 amount) public view returns (uint256) {
        uint256 supply = totalSupply;
        if (supply == 0) return amount;
        return amount * supply / totalAssets();
    }

    /// @inheritdoc ITokenVault
    /// @dev Mints shares proportional to the deposit relative to total holdings.
    function deposit(uint256 amount) external returns (uint256 shares) {
        if (amount == 0) revert ZeroDeposit();
        shares = previewDeposit(amount);
        token.transferFrom(msg.sender, address(this), amount);
        shareBalance[msg.sender] += shares;
        totalSupply += shares;
        emit Deposit(msg.sender, amount, shares);
    }

    /// @inheritdoc ITokenVault
    function redeem(uint256 shares) external returns (uint256 assets) {
        if (shares > shareBalance[msg.sender]) revert InsufficientBalance();
        assets = shares * totalAssets() / totalSupply;
        shareBalance[msg.sender] -= shares;
        totalSupply -= shares;
        token.transfer(msg.sender, assets);
        emit Redeem(msg.sender, shares, assets);
    }
}

interface IERC20 {
    function balanceOf(address) external view returns (uint256);
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
}
