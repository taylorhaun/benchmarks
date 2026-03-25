// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./interfaces/ILiquidityPool.sol";
import "./LPToken.sol";

interface IERC20Minimal {
    function transferFrom(address, address, uint256) external returns (bool);
    function transfer(address, uint256) external returns (bool);
}

/// @title LiquidityPool
/// @notice Constant-product AMM with proportional LP minting and burning.
contract LiquidityPool is ILiquidityPool {
    IERC20Minimal public immutable tokenA;
    IERC20Minimal public immutable tokenB;
    LPToken public immutable lpToken;

    uint256 public override reserveA;
    uint256 public override reserveB;

    error ZeroLiquidity();
    error InsufficientLP();

    constructor(address _tokenA, address _tokenB) {
        tokenA = IERC20Minimal(_tokenA);
        tokenB = IERC20Minimal(_tokenB);
        lpToken = new LPToken();
    }

    /// @inheritdoc ILiquidityPool
    function addLiquidity(uint256 amountA, uint256 amountB) external override returns (uint256 lpAmount) {
        if (amountA == 0 || amountB == 0) revert ZeroLiquidity();

        tokenA.transferFrom(msg.sender, address(this), amountA);
        tokenB.transferFrom(msg.sender, address(this), amountB);

        uint256 totalLP = lpToken.totalSupply();

        if (totalLP == 0) {
            lpAmount = amountA * amountB;
        } else {
            uint256 lpFromA = amountA * totalLP / reserveA;
            uint256 lpFromB = amountB * totalLP / reserveB;
            lpAmount = lpFromA < lpFromB ? lpFromA : lpFromB;
        }

        if (lpAmount == 0) revert ZeroLiquidity();

        reserveA += amountA;
        reserveB += amountB;
        lpToken.mint(msg.sender, lpAmount);

        emit LiquidityAdded(msg.sender, amountA, amountB, lpAmount);
    }

    /// @inheritdoc ILiquidityPool
    function removeLiquidity(uint256 lpAmount) external override returns (uint256 amountA, uint256 amountB) {
        if (lpAmount == 0) revert InsufficientLP();

        uint256 totalLP = lpToken.totalSupply();
        amountA = lpAmount * reserveA / totalLP;
        amountB = lpAmount * reserveB / totalLP;

        lpToken.burn(msg.sender, lpAmount);
        reserveA -= amountA;
        reserveB -= amountB;

        tokenA.transfer(msg.sender, amountA);
        tokenB.transfer(msg.sender, amountB);

        emit LiquidityRemoved(msg.sender, amountA, amountB, lpAmount);
    }

    function lpTokenAddress() external view returns (address) {
        return address(lpToken);
    }
}
