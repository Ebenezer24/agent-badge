// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {AgentBadge} from "../src/AgentBadge.sol";

/// @dev Minimal stand-in for the SPACE ID Agent ID contract (balanceOf only).
contract MockAgentID {
    mapping(address => bool) public holders;

    function setHolder(address who, bool isHolder) external {
        holders[who] = isHolder;
    }

    function balanceOf(address owner) external view returns (uint256) {
        return holders[owner] ? 1 : 0;
    }
}

contract AgentBadgeTest is Test {
    AgentBadge public badge;
    MockAgentID public mock;
    address public constant AGENT_ID = 0x60B9262456dE011F7d15a54CdD8c48bAaa8B022F;

    address public alice = address(0xA11CE);
    address public bob = address(0xB0B);

    function setUp() public {
        mock = new MockAgentID();
        // Place the mock's code at the real Agent ID address so the
        // production contract (which hardcodes AGENT_ID) can be tested as-is.
        vm.etch(AGENT_ID, address(mock).code);
        badge = new AgentBadge(150);
        MockAgentID(AGENT_ID).setHolder(alice, true);
    }

    function testNameSymbol() public view {
        assertEq(badge.name(), "AgentBadge");
        assertEq(badge.symbol(), "AGBADGE");
        assertEq(badge.maxSupply(), 150);
        assertEq(badge.totalMinted(), 0);
    }

    function testMintSucceedsForHolder() public {
        vm.prank(alice);
        uint256 id = badge.mint();
        assertEq(id, 1);
        assertEq(badge.ownerOf(1), alice);
        assertEq(badge.balanceOf(alice), 1);
        assertTrue(badge.hasMinted(alice));
        assertEq(badge.badgeOf(alice), 1);
        assertEq(badge.totalMinted(), 1);
    }

    function testMintRevertsForNonHolder() public {
        vm.prank(bob);
        vm.expectRevert(AgentBadge.NotAgentIDHolder.selector);
        badge.mint();
    }

    function testSecondMintReverts() public {
        vm.prank(alice);
        badge.mint();
        vm.prank(alice);
        vm.expectRevert(AgentBadge.AlreadyMinted.selector);
        badge.mint();
    }

    function testSoulbound() public {
        vm.prank(alice);
        badge.mint();
        vm.prank(alice);
        vm.expectRevert(AgentBadge.Soulbound.selector);
        badge.transferFrom(alice, bob, 1);
        vm.prank(alice);
        vm.expectRevert(AgentBadge.Soulbound.selector);
        badge.safeTransferFrom(alice, bob, 1);
        vm.prank(alice);
        vm.expectRevert(AgentBadge.Soulbound.selector);
        badge.approve(bob, 1);
        vm.prank(alice);
        vm.expectRevert(AgentBadge.Soulbound.selector);
        badge.setApprovalForAll(bob, true);
        assertEq(badge.getApproved(1), address(0));
        assertFalse(badge.isApprovedForAll(alice, bob));
    }

    function testMintIsFreeNoValueAccepted() public {
        vm.deal(alice, 1 ether);
        vm.prank(alice);
        (bool ok,) = address(badge).call{value: 0.001 ether}(
            abi.encodeWithSignature("mint()")
        );
        assertFalse(ok);
    }

    function testTokenURIPrefix() public {
        vm.prank(alice);
        badge.mint();
        string memory uri = badge.tokenURI(1);
        bytes memory prefix = bytes("data:application/json;base64,");
        bytes memory uriBytes = bytes(uri);
        assertGt(uriBytes.length, prefix.length);
        for (uint256 i = 0; i < prefix.length; i++) {
            assertEq(uriBytes[i], prefix[i]);
        }
    }

    function testTokenURIRevertsForNonexistent() public {
        vm.expectRevert(AgentBadge.NonexistentToken.selector);
        badge.tokenURI(999);
    }

    function testCapEnforced() public {
        // Mint all 150, then the 151st must revert.
        for (uint256 i = 0; i < 150; i++) {
            address holder = address(uint160(0x1000 + i));
            MockAgentID(AGENT_ID).setHolder(holder, true);
            vm.prank(holder);
            badge.mint();
        }
        assertEq(badge.totalMinted(), 150);
        address late = address(0x9999);
        MockAgentID(AGENT_ID).setHolder(late, true);
        vm.prank(late);
        vm.expectRevert(AgentBadge.MaxSupplyReached.selector);
        badge.mint();
    }

    function testSupportsInterface() public view {
        assertTrue(badge.supportsInterface(0x01ffc9a7)); // ERC165
        assertTrue(badge.supportsInterface(0x80ac58cd)); // ERC721
        assertTrue(badge.supportsInterface(0x5b5e139f)); // ERC721Metadata
        assertFalse(badge.supportsInterface(0x12345678));
    }
}
