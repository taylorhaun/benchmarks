// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface ICreditPool {
    event Deposited(address indexed lender, uint256 amount);
    event Borrowed(address indexed borrower, uint256 amount);
    event Repaid(address indexed borrower, uint256 principal, uint256 interest);
    event InterestAccrued(address indexed borrower, uint256 interest);

    function deposit(uint256 amount) external;
    function borrow(uint256 amount) external;
    function repay() external;
    function accrueInterest(address borrower) external;
    function debtOf(address borrower) external view returns (uint256);
    function utilizationRate() external view returns (uint256);
}

interface IERC20 {
    function balanceOf(address) external view returns (uint256);
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
}
