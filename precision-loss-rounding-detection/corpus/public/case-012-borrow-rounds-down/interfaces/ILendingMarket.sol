// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface ILendingMarket {
    event Deposited(address indexed lender, uint256 amount, uint256 shares);
    event Borrowed(address indexed borrower, uint256 amount, uint256 debtShares);
    event Repaid(address indexed borrower, uint256 amount, uint256 debtShares);

    function deposit(uint256 amount) external returns (uint256 shares);
    function borrow(uint256 amount) external returns (uint256 debtShares);
    function repay(uint256 debtShareAmount) external returns (uint256 repaid);
    function accrueInterest() external;
    function totalDeposits() external view returns (uint256);
    function totalBorrows() external view returns (uint256);
    function totalBorrowShares() external view returns (uint256);
}
