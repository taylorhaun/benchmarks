// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface ILendingCore {
    event Supplied(address indexed user, uint256 amount);
    event Borrowed(address indexed user, uint256 amount);
    event Repaid(address indexed user, uint256 amount);
    event InterestAccrued(uint256 newIndex, uint256 timestamp);

    function supply(uint256 amount) external;
    function borrow(uint256 amount) external;
    function repay(uint256 amount) external;
    function accrueInterest() external;
    function totalBorrows() external view returns (uint256);
    function totalDeposits() external view returns (uint256);
    function borrowBalanceOf(address user) external view returns (uint256);
    function exchangeRate() external view returns (uint256);
}
