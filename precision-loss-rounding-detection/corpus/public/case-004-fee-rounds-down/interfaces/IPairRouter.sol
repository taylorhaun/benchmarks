// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IPairRouter {
    event Swap(
        address indexed sender,
        address tokenIn,
        address tokenOut,
        uint256 amountIn,
        uint256 amountOut,
        uint256 fee
    );
    event LiquidityAdded(address indexed provider, uint256 amountA, uint256 amountB);
    event FeeUpdated(uint256 oldFee, uint256 newFee);

    function swap(address tokenIn, uint256 amountIn, uint256 minOut) external returns (uint256 amountOut);
    function addLiquidity(uint256 amountA, uint256 amountB) external;
    function getReserves() external view returns (uint256 reserveA, uint256 reserveB);
    function getAmountOut(address tokenIn, uint256 amountIn) external view returns (uint256);
}
