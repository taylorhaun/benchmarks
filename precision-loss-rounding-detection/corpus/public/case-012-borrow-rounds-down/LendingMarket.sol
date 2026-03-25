// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./interfaces/ILendingMarket.sol";
import "./InterestAccrual.sol";

interface IERC20Minimal {
    function transferFrom(address, address, uint256) external returns (bool);
    function transfer(address, uint256) external returns (bool);
}

/// @title LendingMarket
/// @notice Single-asset lending pool. Depositors earn interest paid by borrowers.
///         Debt is tracked with a share-based system for fair interest accrual.
contract LendingMarket is ILendingMarket {
    IERC20Minimal public immutable asset;
    InterestAccrual public immutable interestModel;

    uint256 public override totalDeposits;
    uint256 public override totalBorrows;
    uint256 public override totalBorrowShares;

    mapping(address => uint256) public depositBalance;
    mapping(address => uint256) public borrowShares;

    error ZeroAmount();
    error InsufficientLiquidity();

    constructor(address _asset, uint256 _ratePerSecond) {
        asset = IERC20Minimal(_asset);
        interestModel = new InterestAccrual(_ratePerSecond);
    }

    /// @inheritdoc ILendingMarket
    function accrueInterest() public override {
        uint256 interest = interestModel.accrue(totalBorrows);
        totalBorrows += interest;
        totalDeposits += interest;
    }

    /// @inheritdoc ILendingMarket
    function deposit(uint256 amount) external override returns (uint256 shares) {
        if (amount == 0) revert ZeroAmount();
        accrueInterest();
        asset.transferFrom(msg.sender, address(this), amount);
        depositBalance[msg.sender] += amount;
        totalDeposits += amount;
        shares = amount; // 1:1 deposit tracking (simplified)
        emit Deposited(msg.sender, amount, shares);
    }

    /// @inheritdoc ILendingMarket
    function borrow(uint256 amount) external override returns (uint256 debtShares) {
        if (amount == 0) revert ZeroAmount();
        accrueInterest();
        uint256 available = totalDeposits - totalBorrows;
        if (amount > available) revert InsufficientLiquidity();

        if (totalBorrowShares == 0) {
            debtShares = amount;
        } else {
            debtShares = amount * totalBorrowShares / totalBorrows;
        }

        borrowShares[msg.sender] += debtShares;
        totalBorrowShares += debtShares;
        totalBorrows += amount;
        asset.transfer(msg.sender, amount);
        emit Borrowed(msg.sender, amount, debtShares);
    }

    /// @inheritdoc ILendingMarket
    function repay(uint256 debtShareAmount) external override returns (uint256 repaid) {
        if (debtShareAmount == 0) revert ZeroAmount();
        accrueInterest();
        repaid = debtShareAmount * totalBorrows / totalBorrowShares;
        borrowShares[msg.sender] -= debtShareAmount;
        totalBorrowShares -= debtShareAmount;
        totalBorrows -= repaid;
        asset.transferFrom(msg.sender, address(this), repaid);
        emit Repaid(msg.sender, repaid, debtShareAmount);
    }
}
