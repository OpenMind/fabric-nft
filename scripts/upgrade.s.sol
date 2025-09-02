// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import { Script } from "forge-std/Script.sol";
import { console } from "forge-std/console.sol";

import { Proxy } from "src/universal/Proxy.sol";
import { OMIdentity } from "src/identity/OMIdentity.sol";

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
        upgradeProxies();
    }

    /// @notice Upgrade Proxy
    function upgradeProxies() public broadcast {
        console.log("Upgrading proxies");

        address proxyAddress = vm.envAddress("OM_IDENTITY_PROXY");
        require(proxyAddress != address(0), "OM_IDENTITY_PROXY environment variable not set");

        Proxy omIdentityProxy = Proxy(payable(proxyAddress));
        OMIdentity omIdentity = OMIdentity(addresses["OMIdentity"]);
        omIdentityProxy.upgradeTo(address(omIdentity));

        console.log("Upgraded proxies");
    }

    /// @notice Deploy implementations
    function deployImplementations() public broadcast {
        console.log("Deploying implementations");

        OMIdentity omIdentity = new OMIdentity("OpenMind Identity", "OMI", msg.sender);
        omIdentity.initialize("https://api.openmind.org/metadata/human-operator/", 50000, msg.sender);

        addresses["OMIdentity"] = address(omIdentity);

        console.log("Deployed implementations");
    }

    /// @notice Set implementations
    function setImplementations() public broadcast {
        console.log("Setting implementation");
        OMIdentity omIdentity = OMIdentity(addresses["OMIdentity"]);

        address proxyAddress = vm.envAddress("OM_IDENTITY_PROXY");
        require(proxyAddress != address(0), "OM_IDENTITY_PROXY environment variable not set");

        Proxy omIdentityProxy = Proxy(payable(proxyAddress));
        omIdentityProxy.upgradeTo(address(omIdentity));

        OMIdentity omIdentityProxyContract = OMIdentity(address(omIdentityProxy));
        omIdentityProxyContract.initialize("https://api.openmind.org/metadata/human-operator/", 50000, msg.sender);

        console.log("Set implementation");
    }
}
