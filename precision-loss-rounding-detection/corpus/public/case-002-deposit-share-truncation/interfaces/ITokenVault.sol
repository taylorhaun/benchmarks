// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface ITokenVault {
    event Deposit(address indexed depositor, uint256 amount, uint256 shares);
    event Redeem(address indexed redeemer, uint256 shares, uint256 assets);

    function deposit(uint256 amount) external returns (uint256 shares);
    function redeem(uint256 shares) external returns (uint256 assets);
    function shareBalance(address user) external view returns (uint256);
    function totalAssets() external view returns (uint256);
    function totalSupply() external view returns (uint256);
    function previewDeposit(uint256 amount) external view returns (uint256);
}
