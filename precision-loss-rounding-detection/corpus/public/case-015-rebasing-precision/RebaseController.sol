// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./interfaces/IElasticSupply.sol";

/// @title RebaseController
/// @notice Triggers rebases on the elastic supply token based on a target price.
///         The deviation from target determines the supply adjustment magnitude.
contract RebaseController {
    IElasticSupply public immutable token;
    address public operator;
    uint256 public targetPrice;    // 1e18 scaled
    uint256 public deviationBps;   // minimum deviation to trigger rebase
    uint256 public epoch;
    uint256 public cooldownPeriod;
    uint256 public lastRebaseTime;

    error OnlyOperator();
    error CooldownActive();
    error DeviationTooSmall();

    modifier onlyOperator() {
        if (msg.sender != operator) revert OnlyOperator();
        _;
    }

    constructor(
        address _token,
        uint256 _targetPrice,
        uint256 _deviationBps,
        uint256 _cooldownPeriod
    ) {
        token = IElasticSupply(_token);
        operator = msg.sender;
        targetPrice = _targetPrice;
        deviationBps = _deviationBps;
        cooldownPeriod = _cooldownPeriod;
    }

    /// @notice Trigger a rebase based on the observed market price.
    /// @param marketPrice Current price of the token in 1e18.
    function triggerRebase(uint256 marketPrice) external onlyOperator {
        if (block.timestamp < lastRebaseTime + cooldownPeriod) revert CooldownActive();

        int256 deviation = int256(marketPrice) - int256(targetPrice);
        uint256 absDeviation = deviation < 0 ? uint256(-deviation) : uint256(deviation);
        if (absDeviation * 10000 / targetPrice < deviationBps) revert DeviationTooSmall();

        uint256 currentSupply = token.totalSupply();
        int256 supplyDelta = int256(currentSupply) * deviation / int256(targetPrice);

        token.rebase(supplyDelta);
        epoch++;
        lastRebaseTime = block.timestamp;
    }

    function setOperator(address _operator) external onlyOperator {
        operator = _operator;
    }
}
