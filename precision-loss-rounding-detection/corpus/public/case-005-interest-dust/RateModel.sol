// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title RateModel
/// @notice Piece-wise linear interest rate model based on pool utilization.
///         Below the kink, rates rise slowly; above it, they rise sharply.
contract RateModel {
    uint256 public immutable baseRate;      // annual base rate, 1e18 = 100%
    uint256 public immutable slope1;        // slope below kink
    uint256 public immutable slope2;        // slope above kink
    uint256 public immutable kink;          // utilization kink point (1e18 = 100%)

    /// @param _baseRate   Annual base rate in 1e18 terms
    /// @param _slope1     Rate slope below the kink
    /// @param _slope2     Rate slope above the kink
    /// @param _kink       Utilization kink (e.g. 0.8e18 = 80%)
    constructor(uint256 _baseRate, uint256 _slope1, uint256 _slope2, uint256 _kink) {
        baseRate = _baseRate;
        slope1 = _slope1;
        slope2 = _slope2;
        kink = _kink;
    }

    /// @notice Compute the current borrow rate per second given utilization.
    /// @param utilization Pool utilization as a fraction in 1e18 precision
    /// @return rate       Borrow rate per second in 1e18 precision
    function getBorrowRate(uint256 utilization) external view returns (uint256 rate) {
        uint256 annualRate;
        if (utilization <= kink) {
            annualRate = baseRate + utilization * slope1 / 1e18;
        } else {
            uint256 normalRate = baseRate + kink * slope1 / 1e18;
            annualRate = normalRate + (utilization - kink) * slope2 / 1e18;
        }
        rate = annualRate / 365 days;
    }

    /// @notice View the annual rate for a given utilization level.
    function getAnnualRate(uint256 utilization) external view returns (uint256) {
        if (utilization <= kink) {
            return baseRate + utilization * slope1 / 1e18;
        }
        uint256 normalRate = baseRate + kink * slope1 / 1e18;
        return normalRate + (utilization - kink) * slope2 / 1e18;
    }
}
