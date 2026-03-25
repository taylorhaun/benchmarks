// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IMultiAssetVault {
    event Deposit(address indexed user, address indexed token, uint256 amount, uint256 shares);
    event Withdraw(address indexed user, address indexed token, uint256 shares, uint256 amount);
    event AssetRegistered(address indexed token);

    function deposit(address token, uint256 amount) external returns (uint256 shares);
    function withdraw(address token, uint256 shares) external returns (uint256 amount);
    function shareBalance(address user, address token) external view returns (uint256);
    function totalSharesFor(address token) external view returns (uint256);
    function totalAssetsFor(address token) external view returns (uint256);
    function registerAsset(address token) external;
}
