// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IStakingFarm} from "./interfaces/IStakingFarm.sol";

interface IERC20 {
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
}
interface IEmissionConfig { function rewardPerBlock() external view returns (uint256); }

/// @title StakingFarm
/// @notice MasterChef-style staking with high-precision reward accumulator.
contract StakingFarm is IStakingFarm {
    IERC20 public immutable stakeToken;
    IERC20 public immutable rewardToken;
    IEmissionConfig public emissionConfig;
    uint256 public totalStaked;
    uint256 public accRewardPerShare;
    uint256 public lastRewardBlock;
    uint256 internal constant ACC_PRECISION = 1e36;

    struct UserInfo { uint256 amount; uint256 rewardDebt; uint256 pending; }
    mapping(address => UserInfo) public userInfo;
    error ZeroAmount();
    error InsufficientStake();

    constructor(address _s, address _r, address _c) {
        stakeToken = IERC20(_s); rewardToken = IERC20(_r);
        emissionConfig = IEmissionConfig(_c); lastRewardBlock = block.number;
    }

    function _update() internal {
        if (block.number <= lastRewardBlock) return;
        if (totalStaked == 0) { lastRewardBlock = block.number; return; }
        uint256 r = (block.number - lastRewardBlock) * emissionConfig.rewardPerBlock();
        accRewardPerShare += r * ACC_PRECISION / totalStaked;
        lastRewardBlock = block.number;
        emit PoolUpdated(accRewardPerShare, lastRewardBlock);
    }

    function stake(uint256 amount) external {
        if (amount == 0) revert ZeroAmount();
        _update();
        UserInfo storage u = userInfo[msg.sender];
        if (u.amount > 0) u.pending += u.amount * accRewardPerShare / ACC_PRECISION - u.rewardDebt;
        stakeToken.transferFrom(msg.sender, address(this), amount);
        u.amount += amount; totalStaked += amount;
        u.rewardDebt = u.amount * accRewardPerShare / ACC_PRECISION;
        emit Staked(msg.sender, amount);
    }
    function unstake(uint256 amount) external {
        UserInfo storage u = userInfo[msg.sender];
        if (amount == 0) revert ZeroAmount();
        if (amount > u.amount) revert InsufficientStake();
        _update();
        u.pending += u.amount * accRewardPerShare / ACC_PRECISION - u.rewardDebt;
        u.amount -= amount; totalStaked -= amount;
        u.rewardDebt = u.amount * accRewardPerShare / ACC_PRECISION;
        stakeToken.transfer(msg.sender, amount);
        emit Unstaked(msg.sender, amount);
    }
    function claim() external returns (uint256 reward) {
        _update();
        UserInfo storage u = userInfo[msg.sender];
        uint256 acc = u.amount * accRewardPerShare / ACC_PRECISION;
        reward = u.pending + acc - u.rewardDebt;
        u.pending = 0; u.rewardDebt = acc;
        if (reward > 0) rewardToken.transfer(msg.sender, reward);
        emit RewardClaimed(msg.sender, reward);
    }

    function pendingReward(address _u) external view returns (uint256) {
        UserInfo storage u = userInfo[_u];
        uint256 a = accRewardPerShare;
        if (block.number > lastRewardBlock && totalStaked > 0)
            a += (block.number - lastRewardBlock) * emissionConfig.rewardPerBlock() * ACC_PRECISION / totalStaked;
        return u.pending + u.amount * a / ACC_PRECISION - u.rewardDebt;
    }
}
