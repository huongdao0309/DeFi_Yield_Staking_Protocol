// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {MultiPoolStaking} from "../src/MultiPoolStaking.sol";

contract DeployScript is Script {
    function run() external returns (MultiPoolStaking staking) {
        address admin = vm.envAddress("ADMIN_ADDRESS");
        vm.startBroadcast();
        staking = new MultiPoolStaking(admin);
        vm.stopBroadcast();
    }
}