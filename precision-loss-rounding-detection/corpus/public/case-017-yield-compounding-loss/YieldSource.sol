// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title YieldSource
/// @notice External yield source that provides a rate-per-period for the compounder.
///         The rate is expressed in 1e18 scale (e.g., 1e16 = 1% per period).
contract YieldSource {
    address public immutable vault;
    uint256 public ratePerPeriod; // 1e18 scaled
    uint256 public periodLength;  // seconds per compounding period
    uint256 public lastUpdate;

    error OnlyVault();
    error InvalidRate();

    modifier onlyVault() {
        if (msg.sender != vault) revert OnlyVault();
        _;
    }

    /// @param _ratePerPeriod Yield rate per period in 1e18 (e.g., 5e15 = 0.5%).
    /// @param _periodLength  Duration of each compounding period in seconds.
    constructor(uint256 _ratePerPeriod, uint256 _periodLength) {
        vault = msg.sender;
        ratePerPeriod = _ratePerPeriod;
        periodLength = _periodLength;
        lastUpdate = block.timestamp;
    }

    /// @notice Returns the number of full periods elapsed since last compounding.
    function elapsedPeriods() external view returns (uint256) {
        return (block.timestamp - lastUpdate) / periodLength;
    }

    /// @notice Checkpoint called by the vault after compounding.
    /// @param periodsCompounded The number of periods that were just compounded.
    function checkpoint(uint256 periodsCompounded) external onlyVault {
        lastUpdate += periodsCompounded * periodLength;
    }

    /// @notice Governance: update the yield rate.
    function setRate(uint256 _rate) external onlyVault {
        if (_rate > 1e18) revert InvalidRate();
        ratePerPeriod = _rate;
    }

    /// @notice Current rate getter for the vault.
    function getRate() external view returns (uint256) {
        return ratePerPeriod;
    }
}
