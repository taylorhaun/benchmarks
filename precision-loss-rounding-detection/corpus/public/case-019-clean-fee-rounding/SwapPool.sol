// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ISwapPool} from "./interfaces/ISwapPool.sol";

interface IERC20 {
    function balanceOf(address) external view returns (uint256);
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
}

/// @title SwapPool
/// @notice Constant-product AMM with protocol-level swap fees.
contract SwapPool is ISwapPool {
    IERC20 public immutable tokenA;
    IERC20 public immutable tokenB;
    uint256 public reserveA;
    uint256 public reserveB;
    uint256 public totalLP;
    mapping(address => uint256) public lpBalanceOf;
    uint256 public feeBps;

    error ZeroInput();
    error InvalidToken();
    error InsufficientLP();

    constructor(address _a, address _b, address, uint256 _feeBps) {
        tokenA = IERC20(_a); tokenB = IERC20(_b); feeBps = _feeBps;
    }

    /// @dev Ceiling division for fees: rounds up so protocol collects at least 1 wei.
    function _ceilFee(uint256 amount, uint256 bps) internal pure returns (uint256) {
        return (amount * bps + 9999) / 10000;
    }

    function quoteSwap(address tokenIn, uint256 amountIn) public view returns (uint256 amountOut, uint256 fee) {
        fee = _ceilFee(amountIn, feeBps);
        uint256 net = amountIn - fee;
        (uint256 rIn, uint256 rOut) = tokenIn == address(tokenA)
            ? (reserveA, reserveB) : (reserveB, reserveA);
        amountOut = net * rOut / (rIn + net);
    }

    function swap(address tokenIn, uint256 amountIn) external returns (uint256 amountOut) {
        if (amountIn == 0) revert ZeroInput();
        bool isA = tokenIn == address(tokenA);
        if (!isA && tokenIn != address(tokenB)) revert InvalidToken();
        uint256 fee;
        (amountOut, fee) = quoteSwap(tokenIn, amountIn);
        (isA ? tokenA : tokenB).transferFrom(msg.sender, address(this), amountIn);
        (isA ? tokenB : tokenA).transfer(msg.sender, amountOut);
        if (isA) { reserveA += amountIn - fee; reserveB -= amountOut; }
        else     { reserveB += amountIn - fee; reserveA -= amountOut; }
        emit Swap(msg.sender, tokenIn, amountIn, amountOut, fee);
    }
    function addLiquidity(uint256 amtA, uint256 amtB) external returns (uint256 lp) {
        if (amtA == 0 || amtB == 0) revert ZeroInput();
        tokenA.transferFrom(msg.sender, address(this), amtA);
        tokenB.transferFrom(msg.sender, address(this), amtB);
        if (totalLP == 0) { lp = amtA; }
        else {
            uint256 a = amtA * totalLP / reserveA; uint256 b = amtB * totalLP / reserveB;
            lp = a < b ? a : b;
        }
        reserveA += amtA; reserveB += amtB;
        totalLP += lp; lpBalanceOf[msg.sender] += lp;
        emit LiquidityAdded(msg.sender, amtA, amtB);
    }

    function removeLiquidity(uint256 lp) external returns (uint256 amtA, uint256 amtB) {
        if (lp == 0 || lp > lpBalanceOf[msg.sender]) revert InsufficientLP();
        amtA = lp * reserveA / totalLP; amtB = lp * reserveB / totalLP;
        lpBalanceOf[msg.sender] -= lp; totalLP -= lp;
        reserveA -= amtA; reserveB -= amtB;
        tokenA.transfer(msg.sender, amtA); tokenB.transfer(msg.sender, amtB);
        emit LiquidityRemoved(msg.sender, amtA, amtB);
    }

    function getReserves() external view returns (uint256, uint256) { return (reserveA, reserveB); }
}
