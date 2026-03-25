// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IFlexStaking {
    event Staked(address indexed user, uint256 amount);
    event Unstaked(address indexed user, uint256 amount, uint256 reward);
    event RewardDeposited(uint256 amount);

    function stake(uint256 amount) external;
    function unstake(uint256 amount) external;
    function depositReward(uint256 amount) external;
    function pendingReward(address user) external view returns (uint256);
    function totalStaked() external view returns (uint256);
    function rewardPool() external view returns (uint256);
}
