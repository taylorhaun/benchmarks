// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title EmissionConfig
/// @notice Manages reward emission rates with scheduled halvings.
contract EmissionConfig {
    address public owner;

    uint256 public rewardPerBlock;
    uint256 public halvingInterval;
    uint256 public lastHalvingBlock;
    uint256 public minRewardPerBlock;

    event EmissionRateUpdated(uint256 oldRate, uint256 newRate);
    event HalvingExecuted(uint256 newRate, uint256 blockNumber);

    error Unauthorized();
    error TooEarly();
    error BelowMinimum();

    modifier onlyOwner() {
        if (msg.sender != owner) revert Unauthorized();
        _;
    }

    constructor(uint256 _rewardPerBlock, uint256 _halvingInterval, uint256 _minReward) {
        owner = msg.sender;
        rewardPerBlock = _rewardPerBlock;
        halvingInterval = _halvingInterval;
        lastHalvingBlock = block.number;
        minRewardPerBlock = _minReward;
    }

    /// @notice Manually set emission rate (governance override).
    function setRewardPerBlock(uint256 _rate) external onlyOwner {
        if (_rate < minRewardPerBlock) revert BelowMinimum();
        emit EmissionRateUpdated(rewardPerBlock, _rate);
        rewardPerBlock = _rate;
    }

    /// @notice Execute scheduled halving if enough blocks have passed.
    function executeHalving() external {
        if (block.number < lastHalvingBlock + halvingInterval) revert TooEarly();

        uint256 oldRate = rewardPerBlock;
        uint256 newRate = oldRate / 2;
        if (newRate < minRewardPerBlock) {
            newRate = minRewardPerBlock;
        }

        rewardPerBlock = newRate;
        lastHalvingBlock = block.number;
        emit HalvingExecuted(newRate, block.number);
    }

    function blocksUntilHalving() external view returns (uint256) {
        uint256 nextHalving = lastHalvingBlock + halvingInterval;
        if (block.number >= nextHalving) return 0;
        return nextHalving - block.number;
    }

    function setHalvingInterval(uint256 _interval) external onlyOwner {
        halvingInterval = _interval;
    }

    function transferOwnership(address newOwner) external onlyOwner {
        owner = newOwner;
    }
}
