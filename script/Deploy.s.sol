// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {AgentBadge} from "../src/AgentBadge.sol";

/// @notice Deploy AgentBadge to BNB Smart Chain.
/// @dev Usage (DO NOT run without Eben's explicit approval):
///   forge script script/Deploy.s.sol --rpc-url $BSC_RPC --broadcast --verify
///   (deployer key via --account / --private-key; NEVER commit a key)
contract Deploy is Script {
    uint256 public constant MAX_SUPPLY = 10_000;

    function run() external {
        vm.startBroadcast();
        AgentBadge badge = new AgentBadge(MAX_SUPPLY);
        vm.stopBroadcast();
        console.log("AgentBadge deployed at:", address(badge));
        console.log("maxSupply:", badge.maxSupply());
        console.log("Agent ID contract:", badge.AGENT_ID());
    }
}
