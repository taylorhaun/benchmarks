// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IStakingRewards} from "./interfaces/IStakingRewards.sol";

/// @title StakingRewards
/// @notice Stake tokens and earn proportional reward distributions.
contract StakingRewards is IStakingRewards {
    IERC20 public immutable stakingToken;
    IERC20 public immutable rewardToken;
    uint256 public totalStaked;
    uint256 public rewardRate;
    mapping(address => uint256) public staked;
    mapping(address => uint256) public rewardDebt;

    error ZeroAmount();
    error InsufficientStake();
    error NothingToClaim();

    constructor(address _stakingToken, address _rewardToken) {
        stakingToken = IERC20(_stakingToken);
        rewardToken = IERC20(_rewardToken);
    }

    function stake(uint256 amount) external {
        if (amount == 0) revert ZeroAmount();
        _settle(msg.sender);
        stakingToken.transferFrom(msg.sender, address(this), amount);
        staked[msg.sender] += amount;
        totalStaked += amount;
        emit Staked(msg.sender, amount);
    }

    function unstake(uint256 amount) external {
        if (amount == 0) revert ZeroAmount();
        if (amount > staked[msg.sender]) revert InsufficientStake();
        _settle(msg.sender);
        staked[msg.sender] -= amount;
        totalStaked -= amount;
        stakingToken.transfer(msg.sender, amount);
        emit Unstaked(msg.sender, amount);
    }

    function claimRewards() external returns (uint256 reward) {
        _settle(msg.sender);
        reward = rewardDebt[msg.sender];
        if (reward == 0) revert NothingToClaim();
        rewardDebt[msg.sender] = 0;
        rewardToken.transfer(msg.sender, reward);
        emit RewardsClaimed(msg.sender, reward);
    }

    function pendingReward(address user) external view returns (uint256) {
        return rewardDebt[user] + _calcReward(user);
    }

    function notifyRewardAmount(uint256 amount) external {
        rewardRate = amount;
        emit RewardDistributed(amount);
    }

    function _settle(address user) internal {
        rewardDebt[user] += _calcReward(user);
    }

    /// @dev Proportional reward share based on stake ratio.
    function _calcReward(address user) internal view returns (uint256) {
        if (totalStaked == 0 || staked[user] == 0) return 0;
        return (staked[user] / totalStaked) * rewardRate;
    }
}

interface IERC20 {
    function balanceOf(address) external view returns (uint256);
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
}
