// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IManagedVault} from "./interfaces/IManagedVault.sol";

interface IERC20 {
    function balanceOf(address) external view returns (uint256);
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
}
interface IStrategy { function totalHoldings() external view returns (uint256); }

/// @title ManagedVault
/// @notice Yield-bearing vault with pluggable strategy and explicit rounding control.
contract ManagedVault is IManagedVault {
    IERC20 public immutable asset;
    address public strategy;
    address public governance;
    uint256 public totalShares;
    mapping(address => uint256) public shareBalanceOf;
    enum Rounding { Down, Up }
    error ZeroAmount();
    error InsufficientShares();

    constructor(address _asset, address _gov) { asset = IERC20(_asset); governance = _gov; }
    function setStrategy(address _s) external {
        require(msg.sender == governance, "!gov"); strategy = _s; emit StrategyUpdated(_s);
    }

    function totalAssets() public view returns (uint256) {
        uint256 deployed = strategy != address(0) ? IStrategy(strategy).totalHoldings() : 0;
        return asset.balanceOf(address(this)) + deployed;
    }
    function _mulDiv(uint256 x, uint256 y, uint256 d, Rounding r) internal pure returns (uint256) {
        uint256 result = x * y / d;
        if (r == Rounding.Up && mulmod(x, y, d) > 0) result += 1;
        return result;
    }

    function convertToShares(uint256 assets) public view returns (uint256) {
        uint256 s = totalShares;
        return s == 0 ? assets : _mulDiv(assets, s, totalAssets(), Rounding.Down);
    }

    function convertToAssets(uint256 shares) public view returns (uint256) {
        uint256 s = totalShares;
        return s == 0 ? shares : _mulDiv(shares, totalAssets(), s, Rounding.Down);
    }

    function previewDeposit(uint256 a) external view returns (uint256) { return convertToShares(a); }
    function previewWithdraw(uint256 a) external view returns (uint256) {
        uint256 s = totalShares;
        return s == 0 ? a : _mulDiv(a, s, totalAssets(), Rounding.Up);
    }
    function previewRedeem(uint256 s) external view returns (uint256) { return convertToAssets(s); }

    function deposit(uint256 assets, address receiver) external returns (uint256 shares) {
        if (assets == 0) revert ZeroAmount();
        shares = convertToShares(assets);
        asset.transferFrom(msg.sender, address(this), assets);
        totalShares += shares; shareBalanceOf[receiver] += shares;
        emit Deposit(msg.sender, receiver, assets, shares);
    }
    function withdraw(uint256 assets, address receiver, address owner) external returns (uint256 shares) {
        if (assets == 0) revert ZeroAmount();
        uint256 s = totalShares;
        shares = s == 0 ? assets : _mulDiv(assets, s, totalAssets(), Rounding.Up);
        if (shares > shareBalanceOf[owner]) revert InsufficientShares();
        shareBalanceOf[owner] -= shares; totalShares -= shares;
        asset.transfer(receiver, assets);
        emit Withdraw(msg.sender, receiver, owner, assets, shares);
    }
    function redeem(uint256 shares, address receiver, address owner) external returns (uint256 assets) {
        if (shares == 0) revert ZeroAmount();
        assets = convertToAssets(shares);
        shareBalanceOf[owner] -= shares; totalShares -= shares;
        asset.transfer(receiver, assets);
        emit Withdraw(msg.sender, receiver, owner, assets, shares);
    }
}
