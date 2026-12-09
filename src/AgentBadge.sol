// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title AgentBadge
/// @notice Free soulbound badge for Binance Agent ID holders (1 per Agent ID).
/// @dev Built for the Binance Agent ID Hackathon (submission 2026-11-18 -> 2026-12-09).
///      Agent ID is used as ACCESS CONTROL: only an address that holds an Agent ID
///      (balanceOf > 0 on the SPACE ID Agent ID contract) can mint. No payments,
///      no approvals, no owner powers, no funds ever touch this contract.
///      Soulbound: all transfers and approvals revert.
///      Metadata is fully on-chain (SVG + JSON data URI), so no server is needed.
interface IAgentID {
    function balanceOf(address owner) external view returns (uint256);
}

contract AgentBadge {
    // ------------------------------------------------------------------------
    // Constants
    // ------------------------------------------------------------------------
    string public constant name = "AgentBadge";
    string public constant symbol = "AGBADGE";

    /// @dev SPACE ID Agent ID contract on BNB Smart Chain (ERC-721, non-transferable).
    address public constant AGENT_ID = 0x60B9262456dE011F7d15a54CdD8c48bAaa8B022F;

    uint256 public immutable maxSupply;
    uint256 public totalMinted;

    /// @dev Token IDs of the first 100 badges carry the "Founder" trait.
    uint256 public constant FOUNDER_CUTOFF = 100;

    // ------------------------------------------------------------------------
    // Storage
    // ------------------------------------------------------------------------
    mapping(uint256 => address) private _owners;
    mapping(address => uint256) private _balances;
    mapping(address => bool) public hasMinted;
    mapping(address => uint256) public badgeOf;

    // ------------------------------------------------------------------------
    // Events
    // ------------------------------------------------------------------------
    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);
    event BadgeMinted(address indexed minter, uint256 indexed tokenId);

    // ------------------------------------------------------------------------
    // Errors
    // ------------------------------------------------------------------------
    error NotAgentIDHolder();
    error AlreadyMinted();
    error MaxSupplyReached();
    error Soulbound();
    error NonexistentToken();
    error InvalidAgentIDContract();

    constructor(uint256 maxSupply_) {
        if (maxSupply_ == 0) revert MaxSupplyReached();
        maxSupply = maxSupply_;
    }

    // ------------------------------------------------------------------------
    // Minting — free, gas only, 1 per Agent ID holder
    // ------------------------------------------------------------------------
    function mint() external returns (uint256 tokenId) {
        if (IAgentID(AGENT_ID).balanceOf(msg.sender) == 0) revert NotAgentIDHolder();
        if (hasMinted[msg.sender]) revert AlreadyMinted();
        if (totalMinted >= maxSupply) revert MaxSupplyReached();

        tokenId = ++totalMinted;
        _owners[tokenId] = msg.sender;
        _balances[msg.sender] = 1;
        hasMinted[msg.sender] = true;
        badgeOf[msg.sender] = tokenId;

        emit Transfer(address(0), msg.sender, tokenId);
        emit BadgeMinted(msg.sender, tokenId);
    }

    // ------------------------------------------------------------------------
    // ERC-721 views (minimal)
    // ------------------------------------------------------------------------
    function balanceOf(address owner) external view returns (uint256) {
        if (owner == address(0)) revert NonexistentToken();
        return _balances[owner];
    }

    function ownerOf(uint256 tokenId) external view returns (address) {
        address owner = _owners[tokenId];
        if (owner == address(0)) revert NonexistentToken();
        return owner;
    }

    // ------------------------------------------------------------------------
    // Soulbound: every transfer / approval path reverts
    // ------------------------------------------------------------------------
    function approve(address, uint256) external pure {
        revert Soulbound();
    }

    function setApprovalForAll(address, bool) external pure {
        revert Soulbound();
    }

    function getApproved(uint256) external pure returns (address) {
        return address(0);
    }

    function isApprovedForAll(address, address) external pure returns (bool) {
        return false;
    }

    function transferFrom(address, address, uint256) external pure {
        revert Soulbound();
    }

    function safeTransferFrom(address, address, uint256) external pure {
        revert Soulbound();
    }

    function safeTransferFrom(address, address, uint256, bytes calldata) external pure {
        revert Soulbound();
    }

    function supportsInterface(bytes4 interfaceId) external pure returns (bool) {
        return interfaceId == 0x01ffc9a7 // ERC165
            || interfaceId == 0x80ac58cd // ERC721
            || interfaceId == 0x5b5e139f; // ERC721Metadata
    }

    // ------------------------------------------------------------------------
    // Metadata — fully on-chain SVG, no server
    // ------------------------------------------------------------------------
    function tokenURI(uint256 tokenId) external view returns (string memory) {
        if (_owners[tokenId] == address(0)) revert NonexistentToken();
        string memory trait = tokenId <= FOUNDER_CUTOFF ? "Founder" : "Member";
        string memory svg = string(
            abi.encodePacked(
                "<svg xmlns='http://www.w3.org/2000/svg' width='512' height='512'>",
                "<rect width='512' height='512' fill='#101828'/>",
                "<circle cx='256' cy='190' r='92' fill='#EAB308'/>",
                "<text x='256' y='205' font-size='64' fill='#101828' text-anchor='middle' font-family='sans-serif'>A</text>",
                "<text x='256' y='350' font-size='40' fill='#ffffff' text-anchor='middle' font-family='sans-serif'>AGENT BADGE</text>",
                "<text x='256' y='400' font-size='28' fill='#EAB308' text-anchor='middle' font-family='sans-serif'>",
                trait,
                " #",
                _toString(tokenId),
                "</text>",
                "<text x='256' y='450' font-size='20' fill='#98A2B3' text-anchor='middle' font-family='sans-serif'>1 badge per Agent ID holder</text>",
                "</svg>"
            )
        );
        string memory json = string(
            abi.encodePacked(
                '{"name":"AgentBadge #',
                _toString(tokenId),
                '","description":"Free soulbound badge for Binance Agent ID holders. One per Agent ID, gas only, no payments, no approvals.","image":"data:image/svg+xml;base64,',
                _base64(bytes(svg)),
                '","attributes":[{"trait_type":"Tier","value":"',
                trait,
                '"},{"trait_type":"Agent ID Gated","value":"Yes"}]}'
            )
        );
        return string(abi.encodePacked("data:application/json;base64,", _base64(bytes(json))));
    }

    // ------------------------------------------------------------------------
    // Helpers
    // ------------------------------------------------------------------------
    function _toString(uint256 value) internal pure returns (string memory) {
        if (value == 0) return "0";
        uint256 temp = value;
        uint256 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits -= 1;
            buffer[digits] = bytes1(uint8(48 + uint256(value % 10)));
            value /= 10;
        }
        return string(buffer);
    }

    /// @dev Pure-Solidity Base64 (no assembly) — tokenURI is a view, so gas is irrelevant.
    function _base64(bytes memory data) internal pure returns (string memory) {
        bytes memory table = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
        uint256 len = data.length;
        if (len == 0) return "";
        uint256 encodedLen = 4 * ((len + 2) / 3);
        bytes memory result = new bytes(encodedLen);
        uint256 i;
        uint256 j;
        while (i + 3 <= len) {
            uint256 n = (uint256(uint8(data[i])) << 16) | (uint256(uint8(data[i + 1])) << 8)
                | uint256(uint8(data[i + 2]));
            result[j++] = table[(n >> 18) & 0x3F];
            result[j++] = table[(n >> 12) & 0x3F];
            result[j++] = table[(n >> 6) & 0x3F];
            result[j++] = table[n & 0x3F];
            i += 3;
        }
        if (i + 1 == len) {
            uint256 n = uint256(uint8(data[i])) << 16;
            result[j++] = table[(n >> 18) & 0x3F];
            result[j++] = table[(n >> 12) & 0x3F];
            result[j++] = "=";
            result[j++] = "=";
        } else if (i + 2 == len) {
            uint256 n = (uint256(uint8(data[i])) << 16) | (uint256(uint8(data[i + 1])) << 8);
            result[j++] = table[(n >> 18) & 0x3F];
            result[j++] = table[(n >> 12) & 0x3F];
            result[j++] = table[(n >> 6) & 0x3F];
            result[j++] = "=";
        }
        return string(result);
    }
}
