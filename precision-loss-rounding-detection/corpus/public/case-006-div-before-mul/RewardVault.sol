// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title RewardVault
/// @notice Holds reward tokens and disburses them to the staking contract
///         at a configurable drip rate per epoch.
contract RewardVault {
    address public admin;
    address public stakingContract;
    IERC20 public immutable rewardToken;

    uint256 public rewardPerEpoch;
    uint256 public lastDrip;
    uint256 public constant EPOCH_DURATION = 1 days;

    event Dripped(uint256 amount, uint256 timestamp);
    event RateSet(uint256 oldRate, uint256 newRate);

    error OnlyAdmin();
    error TooEarly();
    error NotConfigured();

    constructor(address _rewardToken, address _stakingContract) {
        admin = msg.sender;
        rewardToken = IERC20(_rewardToken);
        stakingContract = _stakingContract;
        lastDrip = block.timestamp;
    }

    /// @notice Drip one epoch's worth of rewards to the staking contract.
    function drip() external {
        if (block.timestamp < lastDrip + EPOCH_DURATION) revert TooEarly();
        if (rewardPerEpoch == 0) revert NotConfigured();
        uint256 bal = rewardToken.balanceOf(address(this));
        uint256 amount = bal < rewardPerEpoch ? bal : rewardPerEpoch;
        lastDrip = block.timestamp;
        rewardToken.transfer(stakingContract, amount);
        emit Dripped(amount, block.timestamp);
    }

    /// @notice Set the reward drip rate per epoch.
    function setRewardRate(uint256 _rate) external {
        if (msg.sender != admin) revert OnlyAdmin();
        emit RateSet(rewardPerEpoch, _rate);
        rewardPerEpoch = _rate;
    }

    /// @notice View remaining reward balance.
    function remaining() external view returns (uint256) {
        return rewardToken.balanceOf(address(this));
    }
}

interface IERC20 {
    function balanceOf(address) external view returns (uint256);
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
}
