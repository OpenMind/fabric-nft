// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import { Script } from "forge-std/Script.sol";
import { console } from "forge-std/console.sol";

import { Proxy } from "src/universal/Proxy.sol";
import { OMMachineIdentity } from "src/identity/OMMachineIdentity.sol";

/// @title Deploy
/// @notice This script deploys the Points contract.
contract Deploy is Script {
    /// @notice The addresses of the contracts.
    mapping(string => address) public addresses;

    ////////////////////////////////////////////////////////////////
    //                        Modifiers                           //
    ////////////////////////////////////////////////////////////////

    /// @notice Modifier that wraps a function in broadcasting.
    modifier broadcast() {
        vm.startBroadcast(msg.sender);
        _;
        vm.stopBroadcast();
    }

    /// @notice Run the script
    function run() external {
        deployImplementations();
        setImplementations();
    }

    /// @notice Deploy implementations
    function deployImplementations() public broadcast {
        console.log("Deploying implementations");

        OMMachineIdentity omMachineIdentity = new OMMachineIdentity();

        addresses["OMMachineIdentity"] = address(omMachineIdentity);

        console.log("Deployed implementations");
    }

    /// @notice Set implementations
    function setImplementations() public broadcast {
        console.log("Setting implementation");
        OMMachineIdentity omMachineIdentity = OMMachineIdentity(addresses["OMMachineIdentity"]);

        address proxyAddress = vm.envAddress("OMMI_IDENTITY_PROXY");
        require(proxyAddress != address(0), "OMMI_IDENTITY_PROXY environment variable not set");

        Proxy omMachineIdentityProxy = Proxy(payable(proxyAddress));
        omMachineIdentityProxy.upgradeTo(address(omMachineIdentity));

        console.log("Set implementation");
    }
}
