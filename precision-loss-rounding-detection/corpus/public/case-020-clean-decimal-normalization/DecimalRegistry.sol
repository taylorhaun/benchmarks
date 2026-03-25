// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title DecimalRegistry
/// @notice Stores decimal metadata for tokens and provides scale factors for normalization.
contract DecimalRegistry {
    address public admin;

    struct TokenInfo {
        uint8 decimals;
        uint256 scaleFactor;
        bool registered;
    }

    mapping(address => TokenInfo) internal _info;

    event TokenRegistered(address indexed token, uint8 decimals, uint256 scaleFactor);

    error AlreadyRegistered();
    error NotRegistered();
    error Unauthorized();
    error InvalidDecimals();

    modifier onlyAdmin() {
        if (msg.sender != admin) revert Unauthorized();
        _;
    }

    constructor() {
        admin = msg.sender;
    }

    /// @notice Register a token's decimal count. Scale factor is computed as 10^(18 - decimals).
    function register(address token, uint8 decimals) external onlyAdmin {
        if (_info[token].registered) revert AlreadyRegistered();
        if (decimals > 18) revert InvalidDecimals();

        uint256 scaleFactor = 10 ** (18 - uint256(decimals));
        _info[token] = TokenInfo({
            decimals: decimals,
            scaleFactor: scaleFactor,
            registered: true
        });

        emit TokenRegistered(token, decimals, scaleFactor);
    }

    function getDecimals(address token) external view returns (uint8) {
        if (!_info[token].registered) revert NotRegistered();
        return _info[token].decimals;
    }

    function getScaleFactor(address token) external view returns (uint256) {
        if (!_info[token].registered) revert NotRegistered();
        return _info[token].scaleFactor;
    }

    function isRegistered(address token) external view returns (bool) {
        return _info[token].registered;
    }

    function transferAdmin(address newAdmin) external onlyAdmin {
        admin = newAdmin;
    }
}
