// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface ILiquidityPool {
    event LiquidityAdded(address indexed provider, uint256 amountA, uint256 amountB, uint256 lpMinted);
    event LiquidityRemoved(address indexed provider, uint256 amountA, uint256 amountB, uint256 lpBurned);

    function addLiquidity(uint256 amountA, uint256 amountB) external returns (uint256 lpAmount);
    function removeLiquidity(uint256 lpAmount) external returns (uint256 amountA, uint256 amountB);
    function reserveA() external view returns (uint256);
    function reserveB() external view returns (uint256);
    function lpToken() external view returns (address);
}
