// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface ISharePriceVault {
    event Deposit(address indexed user, uint256 assets, uint256 shares);
    event Redeem(address indexed user, uint256 shares, uint256 assets);
    event YieldReported(uint256 amount);

    function deposit(uint256 assets) external returns (uint256 shares);
    function redeem(uint256 shares) external returns (uint256 assets);
    function getSharePrice() external view returns (uint256);
    function totalAssets() external view returns (uint256);
    function totalShares() external view returns (uint256);
    function balanceOf(address user) external view returns (uint256);
}
