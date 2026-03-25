// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./interfaces/IFlexStaking.sol";

interface IERC20Minimal {
    function transferFrom(address, address, uint256) external returns (bool);
    function transfer(address, uint256) external returns (bool);
}

/// @title FlexStaking
/// @notice Flexible staking contract where reward distribution happens
///         proportionally at the time of unstaking. Rewards are drawn from
///         a pool funded by external deposits.
contract FlexStaking is IFlexStaking {
    IERC20Minimal public immutable stakeToken;
    IERC20Minimal public immutable rewardToken;

    uint256 public override totalStaked;
    uint256 public override rewardPool;

    mapping(address => uint256) public staked;

    error ZeroAmount();
    error InsufficientStake();

    constructor(address _stakeToken, address _rewardToken) {
        stakeToken = IERC20Minimal(_stakeToken);
        rewardToken = IERC20Minimal(_rewardToken);
    }

    /// @inheritdoc IFlexStaking
    function stake(uint256 amount) external override {
        if (amount == 0) revert ZeroAmount();
        stakeToken.transferFrom(msg.sender, address(this), amount);
        staked[msg.sender] += amount;
        totalStaked += amount;
        emit Staked(msg.sender, amount);
    }

    /// @inheritdoc IFlexStaking
    function unstake(uint256 amount) external override {
        if (amount == 0 || amount > staked[msg.sender]) revert InsufficientStake();

        uint256 reward = rewardPool * amount / totalStaked;

        staked[msg.sender] -= amount;
        totalStaked -= amount;
        rewardPool -= reward;

        stakeToken.transfer(msg.sender, amount);
        if (reward > 0) {
            rewardToken.transfer(msg.sender, reward);
        }

        emit Unstaked(msg.sender, amount, reward);
    }

    /// @inheritdoc IFlexStaking
    function depositReward(uint256 amount) external override {
        if (amount == 0) revert ZeroAmount();
        rewardToken.transferFrom(msg.sender, address(this), amount);
        rewardPool += amount;
        emit RewardDeposited(amount);
    }

    /// @inheritdoc IFlexStaking
    function pendingReward(address user) external view override returns (uint256) {
        if (totalStaked == 0) return 0;
        return rewardPool * staked[user] / totalStaked;
    }
}
