// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IStrategyVault {
    event Deposit(address indexed caller, address indexed receiver, uint256 assets, uint256 shares);
    event Withdraw(address indexed caller, address indexed receiver, uint256 assets, uint256 shares);
    event HarvestReported(uint256 gain);

    function deposit(uint256 assets, address receiver) external returns (uint256 shares);
    function withdraw(uint256 assets, address receiver) external returns (uint256 shares);
    function redeem(uint256 shares, address receiver) external returns (uint256 assets);
    function totalAssets() external view returns (uint256);
    function shareBalanceOf(address) external view returns (uint256);
    function totalShares() external view returns (uint256);
}
