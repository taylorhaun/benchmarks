// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title ProtocolTreasury
/// @notice Accumulates trading fees collected by the router and distributes them
///         to governance stakeholders.
contract ProtocolTreasury {
    address public governance;

    mapping(address => uint256) public collected;
    address[] public feeTokens;
    mapping(address => bool) internal _registered;

    event FeeReceived(address indexed token, uint256 amount);
    event FeeDistributed(address indexed token, address indexed to, uint256 amount);
    event GovernanceTransferred(address indexed prev, address indexed next);

    error OnlyGovernance();
    error ZeroBalance();

    modifier onlyGov() {
        if (msg.sender != governance) revert OnlyGovernance();
        _;
    }

    constructor() {
        governance = msg.sender;
    }

    /// @notice Record incoming fees for a token. Called by the router after each swap.
    function receiveFee(address token, uint256 amount) external {
        if (!_registered[token]) {
            feeTokens.push(token);
            _registered[token] = true;
        }
        collected[token] += amount;
        emit FeeReceived(token, amount);
    }

    /// @notice Distribute accumulated fees for a given token to governance.
    function distribute(address token) external onlyGov {
        uint256 bal = IERC20(token).balanceOf(address(this));
        if (bal == 0) revert ZeroBalance();
        collected[token] = 0;
        IERC20(token).transfer(governance, bal);
        emit FeeDistributed(token, governance, bal);
    }

    /// @notice Transfer governance control.
    function transferGovernance(address newGov) external onlyGov {
        emit GovernanceTransferred(governance, newGov);
        governance = newGov;
    }

    /// @notice View total collected fees for a token since last distribution.
    function pendingFees(address token) external view returns (uint256) {
        return collected[token];
    }
}

interface IERC20 {
    function balanceOf(address) external view returns (uint256);
    function transfer(address, uint256) external returns (bool);
}
