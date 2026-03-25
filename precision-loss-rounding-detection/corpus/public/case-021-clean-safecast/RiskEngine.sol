// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title RiskEngine
/// @notice Computes margin requirements and health checks for leveraged positions.
///         All price and ratio computations use safe casting.
contract RiskEngine {
    address public admin;

    uint256 public collateralFactor;  // e.g., 7500 = 75%
    uint256 public liquidationThreshold; // e.g., 8500 = 85%
    uint256 public constant BPS = 10000;

    /// @dev Price stored as uint128 for packing, but all math uses uint256.
    struct PriceFeed {
        uint128 collateralPrice;
        uint128 debtPrice;
    }

    PriceFeed internal _prices;

    event PricesUpdated(uint256 colPrice, uint256 debtPrice);
    event RiskParamsUpdated(uint256 cf, uint256 lt);

    error Unauthorized();
    error InvalidParams();
    error ExceedsUint128();

    modifier onlyAdmin() {
        if (msg.sender != admin) revert Unauthorized();
        _;
    }

    constructor(uint256 _cf, uint256 _lt) {
        admin = msg.sender;
        if (_cf >= _lt || _lt > BPS) revert InvalidParams();
        collateralFactor = _cf;
        liquidationThreshold = _lt;
    }

    function _toUint128(uint256 value) internal pure returns (uint128) {
        if (value > type(uint128).max) revert ExceedsUint128();
        return uint128(value);
    }

    function setPrices(uint256 colPrice, uint256 debtPrice) external onlyAdmin {
        _prices.collateralPrice = _toUint128(colPrice);
        _prices.debtPrice = _toUint128(debtPrice);
        emit PricesUpdated(colPrice, debtPrice);
    }

    function setRiskParams(uint256 cf, uint256 lt) external onlyAdmin {
        if (cf >= lt || lt > BPS) revert InvalidParams();
        collateralFactor = cf;
        liquidationThreshold = lt;
        emit RiskParamsUpdated(cf, lt);
    }

    /// @notice Max debt a given collateral amount can support.
    function maxDebtForCollateral(uint256 collateral) external view returns (uint256) {
        uint256 colValue = collateral * uint256(_prices.collateralPrice);
        uint256 maxDebtValue = colValue * collateralFactor / BPS;
        return maxDebtValue / uint256(_prices.debtPrice);
    }

    /// @notice Check if collateral value * LT >= debt value.
    function isAboveLiquidation(uint256 collateral, uint256 debt) external view returns (bool) {
        uint256 colValue = collateral * uint256(_prices.collateralPrice);
        uint256 debtValue = debt * uint256(_prices.debtPrice);
        return colValue * liquidationThreshold / BPS >= debtValue;
    }

    function getCollateralPrice() external view returns (uint256) {
        return uint256(_prices.collateralPrice);
    }

    function getDebtPrice() external view returns (uint256) {
        return uint256(_prices.debtPrice);
    }
}
