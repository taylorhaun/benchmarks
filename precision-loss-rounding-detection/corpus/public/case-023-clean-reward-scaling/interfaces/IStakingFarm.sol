// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IStakingFarm {
    event Staked(address indexed user, uint256 amount);
    event Unstaked(address indexed user, uint256 amount);
    event RewardClaimed(address indexed user, uint256 amount);
    event PoolUpdated(uint256 accRewardPerShare, uint256 lastRewardBlock);

    function stake(uint256 amount) external;
    function unstake(uint256 amount) external;
    function claim() external returns (uint256);
    function pendingReward(address user) external view returns (uint256);
    function totalStaked() external view returns (uint256);
}
