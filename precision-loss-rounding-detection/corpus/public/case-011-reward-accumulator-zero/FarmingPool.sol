// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./interfaces/IFarmingPool.sol";
import "./EmissionSchedule.sol";

interface IERC20Minimal {
    function transferFrom(address, address, uint256) external returns (bool);
    function transfer(address, uint256) external returns (bool);
}

/// @title FarmingPool
/// @notice Staking pool that distributes reward tokens proportionally to stakers
///         using a global accumulator pattern with 1e18 precision scaling.
contract FarmingPool is IFarmingPool {
    IERC20Minimal public immutable stakeToken;
    IERC20Minimal public immutable rewardToken;
    EmissionSchedule public immutable schedule;

    uint256 public override totalStaked;
    uint256 public override accRewardPerShare;
    uint256 public lastRewardBlock;

    struct UserInfo {
        uint256 amount;
        uint256 rewardDebt;
    }
    mapping(address => UserInfo) public userInfo;

    error ZeroAmount();

    constructor(address _stakeToken, address _rewardToken, uint256 _rewardPerBlock, uint256 _halvingInterval) {
        stakeToken = IERC20Minimal(_stakeToken);
        rewardToken = IERC20Minimal(_rewardToken);
        schedule = new EmissionSchedule(_rewardPerBlock, _halvingInterval);
        lastRewardBlock = block.number;
    }

    /// @notice Update the accumulator with newly accrued rewards.
    function _updatePool() internal {
        if (block.number <= lastRewardBlock) return;
        if (totalStaked == 0) {
            lastRewardBlock = block.number;
            return;
        }
        schedule.checkpoint();
        uint256 blocks = block.number - lastRewardBlock;
        uint256 reward = blocks * schedule.rewardPerBlock();
        accRewardPerShare += reward * 1e18 / totalStaked;
        lastRewardBlock = block.number;
    }

    /// @inheritdoc IFarmingPool
    function deposit(uint256 amount) external override {
        if (amount == 0) revert ZeroAmount();
        _updatePool();
        UserInfo storage user = userInfo[msg.sender];
        if (user.amount > 0) {
            uint256 pending = user.amount * accRewardPerShare / 1e18 - user.rewardDebt;
            if (pending > 0) rewardToken.transfer(msg.sender, pending);
        }
        stakeToken.transferFrom(msg.sender, address(this), amount);
        user.amount += amount;
        user.rewardDebt = user.amount * accRewardPerShare / 1e18;
        totalStaked += amount;
        emit Deposited(msg.sender, amount);
    }

    /// @inheritdoc IFarmingPool
    function withdraw(uint256 amount) external override {
        UserInfo storage user = userInfo[msg.sender];
        if (amount == 0 || amount > user.amount) revert ZeroAmount();
        _updatePool();
        uint256 pending = user.amount * accRewardPerShare / 1e18 - user.rewardDebt;
        if (pending > 0) rewardToken.transfer(msg.sender, pending);
        user.amount -= amount;
        user.rewardDebt = user.amount * accRewardPerShare / 1e18;
        totalStaked -= amount;
        stakeToken.transfer(msg.sender, amount);
        emit Withdrawn(msg.sender, amount);
    }

    /// @inheritdoc IFarmingPool
    function claim() external override returns (uint256 pending) {
        _updatePool();
        UserInfo storage user = userInfo[msg.sender];
        pending = user.amount * accRewardPerShare / 1e18 - user.rewardDebt;
        if (pending > 0) rewardToken.transfer(msg.sender, pending);
        user.rewardDebt = user.amount * accRewardPerShare / 1e18;
        emit RewardClaimed(msg.sender, pending);
    }

    /// @inheritdoc IFarmingPool
    function pendingReward(address _user) external view override returns (uint256) {
        UserInfo storage user = userInfo[_user];
        uint256 acc = accRewardPerShare;
        if (block.number > lastRewardBlock && totalStaked > 0) {
            uint256 blocks = block.number - lastRewardBlock;
            uint256 reward = blocks * schedule.rewardPerBlock();
            acc += reward * 1e18 / totalStaked;
        }
        return user.amount * acc / 1e18 - user.rewardDebt;
    }
}
