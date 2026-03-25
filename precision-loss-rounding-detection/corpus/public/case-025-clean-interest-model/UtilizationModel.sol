// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title UtilizationModel
/// @notice Piecewise-linear interest rate model based on pool utilization.
///         Below the kink, rates increase linearly. Above it, rates jump sharply.
contract UtilizationModel {
    uint256 public baseRate;
    uint256 public slope1;
    uint256 public slope2;
    uint256 public kink;

    uint256 internal constant SCALE = 1e18;

    address public admin;

    event ParamsUpdated(uint256 baseRate, uint256 slope1, uint256 slope2, uint256 kink);

    error Unauthorized();
    error InvalidKink();

    modifier onlyAdmin() {
        if (msg.sender != admin) revert Unauthorized();
        _;
    }

    constructor(uint256 _baseRate, uint256 _slope1, uint256 _slope2, uint256 _kink) {
        if (_kink > SCALE) revert InvalidKink();
        admin = msg.sender;
        baseRate = _baseRate;
        slope1 = _slope1;
        slope2 = _slope2;
        kink = _kink;
    }

    /// @notice Utilization ratio = borrows / (cash + borrows), scaled to 1e18.
    function utilization(uint256 cash, uint256 borrows) public pure returns (uint256) {
        uint256 total = cash + borrows;
        if (total == 0) return 0;
        return borrows * SCALE / total;
    }

    /// @notice Per-second borrow rate scaled to 1e18.
    function getBorrowRate(uint256 cash, uint256 borrows) external view returns (uint256) {
        uint256 util = utilization(cash, borrows);

        if (util <= kink) {
            return baseRate + util * slope1 / SCALE;
        } else {
            uint256 normalRate = baseRate + kink * slope1 / SCALE;
            uint256 excessUtil = util - kink;
            return normalRate + excessUtil * slope2 / SCALE;
        }
    }

    function setParams(
        uint256 _baseRate,
        uint256 _slope1,
        uint256 _slope2,
        uint256 _kink
    ) external onlyAdmin {
        if (_kink > SCALE) revert InvalidKink();
        baseRate = _baseRate;
        slope1 = _slope1;
        slope2 = _slope2;
        kink = _kink;
        emit ParamsUpdated(_baseRate, _slope1, _slope2, _kink);
    }

    function transferAdmin(address newAdmin) external onlyAdmin {
        admin = newAdmin;
    }
}
