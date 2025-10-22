// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

interface IERC20 {
    function transferFrom(
        address from,
        address to,
        uint256 amount
    ) external returns (bool);
}

contract Permit2Minimal {
    string public constant name = "Permit2Minimal";
    bytes32 public immutable DOMAIN_SEPARATOR;

    // The typehashes,
    // "TokenPermissions": [{ "name": "token", "type": "address" }, { "name": "amount", "type": "uint256" }],
    bytes32 public constant TOKEN_PERMISSIONS_TYPEHASH =
        keccak256("TokenPermissions(address token, uint256 amount)");

    bytes32 public constant PERMIT_TRANSFER_FROM_TYPEHASH =
        keccak256(
            "PermitTransferFrom(TokenPermisions permitted, address spender, uint256 nonce, uint256 deadline)TokenPermissions(address token, uint256 amount)"
        );

    // SREAD this mapping for your nonce, when signing off-chain
    mapping(address => uint256) public nonces;

    struct TokenPermissions {
        address token;
        uint256 amount;
    }

    struct PermitTransferFrom {
        TokenPermissions permitted;
        address spender;
        uint256 nonce;
        uint256 deadline;
    }

    // Event, jsut in case
    event PermitUsed(
        address indexed owner,
        address indexed spender,
        address indexed token,
        uint256 amount,
        uint256 nonce
    );

    constructor() {
        DOMAIN_SEPARATOR = keccak256(
            abi.encode(
                keccak256(
                    "EIP712Domain(string name, uint256 chainId, address verifyingContract)"
                ),
                keccak256(bytes(name)),
                block.chainid,
                address(this)
            )
        );
    }

    function permitTransferFrom(
        PermitTransferFrom calldata permit,
        address owner,
        address to,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external {
        // Check nonce, deadline and msg.sender
        require(block.timestamp <= permit.deadline, "permit expired");
        require(msg.sender == permit.spender, "unauthorized spender");

        require(permit.nonce == nonces[owner], "invalid nonce");
        nonces[owner]++;

        bytes32 digest = _getDigest(permit);

        address recoveredAddress = ecrecover(digest, v, r, s);
        require(recoveredAddress != address(0), "invalid sig");
        require(
            recoveredAddress == owner,
            "owner should be giving the signatpure ofc"
        );

        // Now we can transfer the tokens, as we've checked the offchain signature
        bool success = IERC20(permit.permitted.token).transferFrom(
            owner,
            to,
            permit.permitted.amount
        );

        require(success, "transfer from failed");

        emit PermitUsed(
            owner,
            permit.spender,
            permit.permitted.token,
            permit.permitted.amount,
            permit.nonce
        );
    }

    function _getDigest(
        PermitTransferFrom calldata permit
    ) internal view returns (bytes32) {
        bytes32 permittedHash = keccak256(
            abi.encode(
                TOKEN_PERMISSIONS_TYPEHASH,
                permit.permitted.token,
                permit.permitted.amount
            )
        );

        bytes32 structHash = keccak256(
            abi.encode(
                PERMIT_TRANSFER_FROM_TYPEHASH,
                permittedHash,
                permit.spender,
                permit.nonce,
                permit.deadline
            )
        );

        // "\x19\x01" ‖ domainSeparator ‖ hashStruct(message)

        return
            keccak256(
                abi.encodePacked("\x19\x01", DOMAIN_SEPARATOR, structHash)
            );
    }
}
