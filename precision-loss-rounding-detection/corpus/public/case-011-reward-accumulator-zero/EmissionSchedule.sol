// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title EmissionSchedule
/// @notice Manages reward emission rate with optional halving over epochs.
contract EmissionSchedule {
    address public immutable farmingPool;
    uint256 public rewardPerBlock;
    uint256 public lastHalvingBlock;
    uint256 public halvingInterval;

    error OnlyFarmingPool();
    error InvalidRate();

    modifier onlyPool() {
        if (msg.sender != farmingPool) revert OnlyFarmingPool();
        _;
    }

    constructor(uint256 _rewardPerBlock, uint256 _halvingInterval) {
        farmingPool = msg.sender;
        rewardPerBlock = _rewardPerBlock;
        halvingInterval = _halvingInterval;
        lastHalvingBlock = block.number;
    }

    /// @notice Returns the current emission rate after applying any pending halvings.
    function currentRate() external view returns (uint256) {
        uint256 elapsed = block.number - lastHalvingBlock;
        uint256 halvings = halvingInterval > 0 ? elapsed / halvingInterval : 0;
        uint256 rate = rewardPerBlock;
        for (uint256 i = 0; i < halvings && rate > 0; i++) {
            rate /= 2;
        }
        return rate;
    }

    /// @notice Called by the farming pool to checkpoint halvings on state-changing calls.
    function checkpoint() external onlyPool {
        if (halvingInterval == 0) return;
        uint256 elapsed = block.number - lastHalvingBlock;
        uint256 halvings = elapsed / halvingInterval;
        for (uint256 i = 0; i < halvings && rewardPerBlock > 0; i++) {
            rewardPerBlock /= 2;
        }
        if (halvings > 0) {
            lastHalvingBlock += halvings * halvingInterval;
        }
    }

    /// @notice Owner (pool deployer) can update the base emission rate.
    function setRewardPerBlock(uint256 _rate) external onlyPool {
        if (_rate == 0) revert InvalidRate();
        rewardPerBlock = _rate;
    }
}
