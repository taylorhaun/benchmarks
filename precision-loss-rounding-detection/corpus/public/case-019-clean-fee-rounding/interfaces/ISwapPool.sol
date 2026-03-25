// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface ISwapPool {
    event Swap(address indexed sender, address tokenIn, uint256 amountIn, uint256 amountOut, uint256 fee);
    event LiquidityAdded(address indexed provider, uint256 amountA, uint256 amountB);
    event LiquidityRemoved(address indexed provider, uint256 amountA, uint256 amountB);
    event FeesCollected(address indexed collector, uint256 amount);

    function swap(address tokenIn, uint256 amountIn) external returns (uint256 amountOut);
    function addLiquidity(uint256 amountA, uint256 amountB) external returns (uint256 lpShares);
    function removeLiquidity(uint256 lpShares) external returns (uint256 amountA, uint256 amountB);
    function getReserves() external view returns (uint256, uint256);
    function quoteSwap(address tokenIn, uint256 amountIn) external view returns (uint256 amountOut, uint256 fee);
}
