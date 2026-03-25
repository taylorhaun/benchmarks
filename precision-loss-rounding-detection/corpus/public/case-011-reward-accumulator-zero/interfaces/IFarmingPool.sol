// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IFarmingPool {
    event Deposited(address indexed user, uint256 amount);
    event Withdrawn(address indexed user, uint256 amount);
    event RewardClaimed(address indexed user, uint256 reward);

    function deposit(uint256 amount) external;
    function withdraw(uint256 amount) external;
    function claim() external returns (uint256);
    function pendingReward(address user) external view returns (uint256);
    function totalStaked() external view returns (uint256);
    function accRewardPerShare() external view returns (uint256);
}
