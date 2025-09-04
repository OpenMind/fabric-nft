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
        deployProxies();
        deployImplementations();
        setImplementation();
    }

    /// @notice Deploy Proxy
    function deployProxies() public {
        console.log("Deploying proxies");

        deployERC1967ProxyWithOwner("OMMachineIdentityProxy", msg.sender);
    }

    /// @notice Deploy implementations
    function deployImplementations() public broadcast {
        console.log("Deploying implementations");

        OMMachineIdentity omMachineIdentity = new OMMachineIdentity();

        addresses["OMMachineIdentity"] = address(omMachineIdentity);

        console.log("Deployed implementations");
    }

    /// @notice Set implementation
    function setImplementation() public broadcast {
        console.log("Setting implementation");
        OMMachineIdentity omMachineIdentity = OMMachineIdentity(addresses["OMMachineIdentity"]);

        Proxy omMachineIdentityProxy = Proxy(payable(addresses["OMMachineIdentityProxy"]));
        omMachineIdentityProxy.upgradeTo(address(omMachineIdentity));

        OMMachineIdentity omMachineIdentityProxyContract = OMMachineIdentity(address(omMachineIdentityProxy));
        omMachineIdentityProxyContract.initialize("OpenMind Machine Identity", "OMMI", "https://api.openmind.org/metadata/machine/", 50000, msg.sender);

        console.log("Set implementation");
    }

    /// @notice Deploy ERC1967 Proxy with owner
    /// @param _name The name of the proxy
    /// @param _proxyOwner The owner of the proxy
    function deployERC1967ProxyWithOwner(string memory _name, address _proxyOwner) public broadcast returns (address) {
        console.log("Deploying ERC1967 Proxy with owner: %s", _name);

        Proxy proxy = new Proxy({ _admin: _proxyOwner });

        console.log("Deployed ERC1967 Proxy with owner: %s", _name);

        addresses[_name] = address(proxy);

        return address(proxy);
    }
}
