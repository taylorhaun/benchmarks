// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IAutoCompounder {
    event Deposited(address indexed user, uint256 amount);
    event Withdrawn(address indexed user, uint256 amount, uint256 yield);
    event Compounded(uint256 periods, uint256 newBalance);

    function deposit(uint256 amount) external;
    function withdraw() external returns (uint256 principal, uint256 yield);
    function compound(uint256 periods) external;
    function balanceOf(address user) external view returns (uint256);
    function totalAssets() external view returns (uint256);
}
