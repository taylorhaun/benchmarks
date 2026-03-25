// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IDefensiveVault} from "./interfaces/IDefensiveVault.sol";

interface IERC20 {
    function balanceOf(address) external view returns (uint256);
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
}
interface IDepositGuard { function checkDeposit(address, uint256) external view returns (bool); }

/// @title DefensiveVault
/// @notice ERC4626-style vault with virtual share and asset offsets to mitigate
///         exchange rate manipulation from first-depositor inflation attacks.
contract DefensiveVault is IDefensiveVault {
    IERC20 public immutable asset;
    IDepositGuard public depositGuard;
    address public governance;
    uint256 public totalShares;
    mapping(address => uint256) public shareBalanceOf;
    uint256 internal constant VIRTUAL_SHARES = 1e8;
    uint256 internal constant VIRTUAL_ASSETS = 1;
    uint256 public depositCap;

    error ZeroAmount();
    error InsufficientShares();
    error DepositExceedsCap();
    error DepositBlocked();

    constructor(address _a, address _g, uint256 _cap) {
        asset = IERC20(_a); depositGuard = IDepositGuard(_g);
        governance = msg.sender; depositCap = _cap;
    }

    function totalAssets() public view returns (uint256) { return asset.balanceOf(address(this)); }
    function totalSupply() external view returns (uint256) { return totalShares; }

    function convertToShares(uint256 a) public view returns (uint256) {
        return a * (totalShares + VIRTUAL_SHARES) / (totalAssets() + VIRTUAL_ASSETS);
    }
    function convertToAssets(uint256 s) public view returns (uint256) {
        return s * (totalAssets() + VIRTUAL_ASSETS) / (totalShares + VIRTUAL_SHARES);
    }
    function _sharesUp(uint256 a) internal view returns (uint256) {
        uint256 num = a * (totalShares + VIRTUAL_SHARES);
        uint256 den = totalAssets() + VIRTUAL_ASSETS;
        return (num + den - 1) / den;
    }
    function maxDeposit(address) external view returns (uint256) {
        uint256 t = totalAssets(); return t >= depositCap ? 0 : depositCap - t;
    }

    function deposit(uint256 assets, address receiver) external returns (uint256 shares) {
        if (assets == 0) revert ZeroAmount();
        if (totalAssets() + assets > depositCap) revert DepositExceedsCap();
        if (!depositGuard.checkDeposit(receiver, assets)) revert DepositBlocked();
        shares = convertToShares(assets);
        asset.transferFrom(msg.sender, address(this), assets);
        totalShares += shares; shareBalanceOf[receiver] += shares;
        emit Deposit(msg.sender, receiver, assets, shares);
    }
    function withdraw(uint256 assets, address receiver) external returns (uint256 shares) {
        if (assets == 0) revert ZeroAmount();
        shares = _sharesUp(assets);
        if (shares > shareBalanceOf[msg.sender]) revert InsufficientShares();
        shareBalanceOf[msg.sender] -= shares; totalShares -= shares;
        asset.transfer(receiver, assets);
        emit Withdraw(msg.sender, receiver, assets, shares);
    }

    function redeem(uint256 shares, address receiver) external returns (uint256 assets) {
        if (shares == 0) revert ZeroAmount();
        if (shares > shareBalanceOf[msg.sender]) revert InsufficientShares();
        assets = convertToAssets(shares);
        shareBalanceOf[msg.sender] -= shares; totalShares -= shares;
        asset.transfer(receiver, assets);
        emit Withdraw(msg.sender, receiver, assets, shares);
    }
}
