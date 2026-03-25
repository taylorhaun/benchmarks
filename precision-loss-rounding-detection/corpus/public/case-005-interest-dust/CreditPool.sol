// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ICreditPool, IERC20} from "./interfaces/ICreditPool.sol";
import {RateModel} from "./RateModel.sol";

/// @notice Lending pool with interest accrual via an external rate model.
contract CreditPool is ICreditPool {
    IERC20 public immutable asset;
    RateModel public immutable rateModel;
    uint256 public totalDeposits;
    uint256 public totalBorrowed;
    struct Loan { uint256 principal; uint256 accrued; uint256 lastUpdate; }
    mapping(address => Loan) public loans;
    uint256 internal constant SECONDS_PER_YEAR = 365 days;

    error ZeroAmount();
    error InsufficientLiquidity();
    error NoOutstandingDebt();

    constructor(address _asset, address _rateModel) {
        asset = IERC20(_asset);
        rateModel = RateModel(_rateModel);
    }

    function deposit(uint256 amount) external {
        if (amount == 0) revert ZeroAmount();
        asset.transferFrom(msg.sender, address(this), amount);
        totalDeposits += amount;
        emit Deposited(msg.sender, amount);
    }

    function utilizationRate() public view returns (uint256) {
        return totalDeposits == 0 ? 0 : totalBorrowed * 1e18 / totalDeposits;
    }

    function borrow(uint256 amount) external {
        if (amount == 0) revert ZeroAmount();
        if (amount > totalDeposits - totalBorrowed) revert InsufficientLiquidity();
        _accrue(msg.sender);
        loans[msg.sender].principal += amount;
        loans[msg.sender].lastUpdate = block.timestamp;
        totalBorrowed += amount;
        asset.transfer(msg.sender, amount);
        emit Borrowed(msg.sender, amount);
    }

    function repay() external {
        _accrue(msg.sender);
        Loan storage loan = loans[msg.sender];
        uint256 owed = loan.principal + loan.accrued;
        if (owed == 0) revert NoOutstandingDebt();
        asset.transferFrom(msg.sender, address(this), owed);
        totalBorrowed -= loan.principal;
        emit Repaid(msg.sender, loan.principal, loan.accrued);
        loan.principal = 0;
        loan.accrued = 0;
    }

    function accrueInterest(address borrower) external { _accrue(borrower); }

    function debtOf(address borrower) external view returns (uint256) {
        Loan memory l = loans[borrower];
        return l.principal + l.accrued + _pending(borrower);
    }

    function _accrue(address b) internal {
        uint256 p = _pending(b);
        if (p > 0) { loans[b].accrued += p; emit InterestAccrued(b, p); }
        loans[b].lastUpdate = block.timestamp;
    }

    function _pending(address b) internal view returns (uint256) {
        Loan memory l = loans[b];
        if (l.principal == 0 || l.lastUpdate == 0) return 0;
        uint256 rate = rateModel.getBorrowRate(utilizationRate());
        return l.principal * rate * (block.timestamp - l.lastUpdate) / SECONDS_PER_YEAR / 1e18;
    }
}
