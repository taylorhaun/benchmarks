// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title DepositGuard
/// @notice Rate-limits deposits and enforces per-user caps.
contract DepositGuard {
    address public admin;

    uint256 public userCap;
    uint256 public windowDuration;

    struct UserState {
        uint128 deposited;
        uint64 windowStart;
        bool whitelisted;
    }

    mapping(address => UserState) internal _state;

    event UserWhitelisted(address indexed user);
    event UserCapUpdated(uint256 newCap);

    error Unauthorized();
    error ExceedsUint128();

    modifier onlyAdmin() {
        if (msg.sender != admin) revert Unauthorized();
        _;
    }

    constructor(uint256 _userCap, uint256 _windowDuration) {
        admin = msg.sender;
        userCap = _userCap;
        windowDuration = _windowDuration;
    }

    function _safeToUint128(uint256 val) internal pure returns (uint128) {
        if (val > type(uint128).max) revert ExceedsUint128();
        return uint128(val);
    }

    function checkDeposit(address user, uint256 amount) external view returns (bool) {
        UserState storage st = _state[user];
        if (st.whitelisted) return true;

        uint256 deposited = uint256(st.deposited);
        if (block.timestamp > uint256(st.windowStart) + windowDuration) {
            deposited = 0;
        }
        return deposited + amount <= userCap;
    }

    function recordDeposit(address user, uint256 amount) external {
        UserState storage st = _state[user];
        if (block.timestamp > uint256(st.windowStart) + windowDuration) {
            st.deposited = 0;
            st.windowStart = uint64(block.timestamp);
        }
        uint256 newTotal = uint256(st.deposited) + amount;
        st.deposited = _safeToUint128(newTotal);
    }

    function whitelist(address user) external onlyAdmin {
        _state[user].whitelisted = true;
        emit UserWhitelisted(user);
    }

    function setUserCap(uint256 newCap) external onlyAdmin {
        userCap = newCap;
        emit UserCapUpdated(newCap);
    }

    function getUserState(address user) external view returns (uint256 deposited, uint256 windowStart, bool whitelisted) {
        UserState storage st = _state[user];
        return (uint256(st.deposited), uint256(st.windowStart), st.whitelisted);
    }
}
