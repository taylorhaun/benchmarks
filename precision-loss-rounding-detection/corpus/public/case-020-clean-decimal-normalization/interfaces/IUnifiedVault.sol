// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IUnifiedVault {
    event Deposit(address indexed user, address indexed token, uint256 amount, uint256 shares);
    event Withdraw(address indexed user, address indexed token, uint256 shares, uint256 amount);
    event TokenAdded(address indexed token, uint8 decimals);

    function deposit(address token, uint256 amount) external returns (uint256 shares);
    function withdraw(address token, uint256 shares) external returns (uint256 amount);
    function shareBalanceOf(address user) external view returns (uint256);
    function totalShares() external view returns (uint256);
    function totalNormalizedAssets() external view returns (uint256);
}
