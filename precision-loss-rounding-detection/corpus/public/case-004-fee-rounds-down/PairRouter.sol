// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IPairRouter} from "./interfaces/IPairRouter.sol";

/// @title PairRouter
/// @notice Constant-product AMM router for a single pair with basis-point fees.
contract PairRouter is IPairRouter {
    address public immutable tokenA;
    address public immutable tokenB;
    address public treasury;
    uint256 public reserveA;
    uint256 public reserveB;
    uint256 public feeBps;

    error InvalidToken();
    error SlippageExceeded();
    error ZeroAmount();

    constructor(address _tokenA, address _tokenB, address _treasury, uint256 _feeBps) {
        tokenA = _tokenA;
        tokenB = _tokenB;
        treasury = _treasury;
        feeBps = _feeBps;
    }

    /// @inheritdoc IPairRouter
    function addLiquidity(uint256 amountA, uint256 amountB) external {
        IERC20(tokenA).transferFrom(msg.sender, address(this), amountA);
        IERC20(tokenB).transferFrom(msg.sender, address(this), amountB);
        reserveA += amountA;
        reserveB += amountB;
        emit LiquidityAdded(msg.sender, amountA, amountB);
    }

    /// @inheritdoc IPairRouter
    function getReserves() external view returns (uint256, uint256) {
        return (reserveA, reserveB);
    }

    /// @notice Compute the output amount for a given input, net of fee.
    function getAmountOut(address tokenIn, uint256 amountIn) public view returns (uint256) {
        (uint256 rIn, uint256 rOut) = tokenIn == tokenA ? (reserveA, reserveB) : (reserveB, reserveA);
        uint256 fee = amountIn * feeBps / 10000;
        uint256 netIn = amountIn - fee;
        return netIn * rOut / (rIn + netIn);
    }

    /// @inheritdoc IPairRouter
    function swap(address tokenIn, uint256 amountIn, uint256 minOut) external returns (uint256 amountOut) {
        if (amountIn == 0) revert ZeroAmount();
        if (tokenIn != tokenA && tokenIn != tokenB) revert InvalidToken();
        address tokenOut = tokenIn == tokenA ? tokenB : tokenA;

        uint256 fee = amountIn * feeBps / 10000;
        uint256 netIn = amountIn - fee;
        (uint256 rIn, uint256 rOut) = tokenIn == tokenA ? (reserveA, reserveB) : (reserveB, reserveA);
        amountOut = netIn * rOut / (rIn + netIn);
        if (amountOut < minOut) revert SlippageExceeded();

        IERC20(tokenIn).transferFrom(msg.sender, address(this), amountIn);
        if (fee > 0) IERC20(tokenIn).transfer(treasury, fee);
        IERC20(tokenOut).transfer(msg.sender, amountOut);

        if (tokenIn == tokenA) { reserveA += netIn; reserveB -= amountOut; }
        else { reserveB += netIn; reserveA -= amountOut; }
        emit Swap(msg.sender, tokenIn, tokenOut, amountIn, amountOut, fee);
    }
}

interface IERC20 {
    function balanceOf(address) external view returns (uint256);
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
}
