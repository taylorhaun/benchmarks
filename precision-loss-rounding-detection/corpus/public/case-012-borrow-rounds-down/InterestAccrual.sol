// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title InterestAccrual
/// @notice Computes and tracks accrued interest on outstanding borrows.
///         Uses a simple per-second linear interest model.
contract InterestAccrual {
    uint256 public ratePerSecond; // scaled by 1e18
    uint256 public lastAccrual;
    address public immutable market;

    error OnlyMarket();
    error RateTooHigh();

    modifier onlyMarket() {
        if (msg.sender != market) revert OnlyMarket();
        _;
    }

    /// @param _ratePerSecond Annual interest rate converted to per-second, scaled 1e18.
    constructor(uint256 _ratePerSecond) {
        market = msg.sender;
        ratePerSecond = _ratePerSecond;
        lastAccrual = block.timestamp;
    }

    /// @notice Calculates interest owed since the last accrual.
    /// @param principal Current total borrows.
    /// @return interest The additional interest amount.
    function accrue(uint256 principal) external onlyMarket returns (uint256 interest) {
        uint256 elapsed = block.timestamp - lastAccrual;
        if (elapsed == 0) return 0;
        interest = principal * ratePerSecond * elapsed / 1e18;
        lastAccrual = block.timestamp;
    }

    /// @notice View-only interest projection.
    function pendingInterest(uint256 principal) external view returns (uint256) {
        uint256 elapsed = block.timestamp - lastAccrual;
        return principal * ratePerSecond * elapsed / 1e18;
    }

    /// @notice Update the interest rate (governance controlled via market).
    function setRate(uint256 _ratePerSecond) external onlyMarket {
        if (_ratePerSecond > 1e15) revert RateTooHigh(); // sanity cap
        ratePerSecond = _ratePerSecond;
    }
}
