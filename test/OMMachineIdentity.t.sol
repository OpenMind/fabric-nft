// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

// Testing utilities
import "forge-std/Test.sol";

// Target contract
import { Proxy } from "src/universal/Proxy.sol";
import { OMMachineIdentity } from "src/identity/OMMachineIdentity.sol";

contract OMMachineIdentityTest is Test {
    OMMachineIdentity public omMachineIdentity;
    Proxy public proxy;

    address public owner = address(0x123);
    address public addr1 = address(0x456);
    address public addr2 = address(0x789);
    address public addr3 = address(0xABC);

    string constant MACHINE_TYPE_1 = "GPU_WORKER";
    string constant MACHINE_TYPE_2 = "CPU_WORKER";
    string constant MACHINE_TYPE_3 = "STORAGE_NODE";
    string constant MACHINE_NAME_1 = "gpu-worker-01";
    string constant MACHINE_NAME_2 = "cpu-worker-01";
    string constant MACHINE_NAME_3 = "storage-node-01";
    string constant API_KEY_1 = "api_key_001";
    string constant API_KEY_2 = "api_key_002";
    string constant API_KEY_3 = "api_key_003";

    function setUp() public {
        proxy = new Proxy({ _admin: owner });
        omMachineIdentity = new OMMachineIdentity();

        vm.prank(owner);
        proxy.upgradeTo(address(omMachineIdentity));

        omMachineIdentity = OMMachineIdentity(address(proxy));
        omMachineIdentity.initialize(
            "OpenMind Machine Identity",
            "OMMI",
            "https://api.openmind.org/metadata/machine/",
            100,
            owner
        );
    }

    /// @dev Test that the version is set correctly.
    function testVersion() public view {
        assertEq(omMachineIdentity.version(), "v1.1.0");
    }

    /// @dev Test that the owner is set correctly.
    function testOwner() public view {
        assertEq(omMachineIdentity.owner(), owner);
    }

    /// @dev Test that the max supply is set correctly.
    function testMaxSupply() public view {
        assertEq(omMachineIdentity.maxSupply(), 100);
    }

    /// @dev Test that the owner can mint a token with machine data.
    function testOwnerCanMint() public {
        vm.prank(owner);
        uint256 tokenId = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);

        assertEq(tokenId, 1);
        assertEq(omMachineIdentity.ownerOf(tokenId), addr1);

        OMMachineIdentity.MachineData memory data = omMachineIdentity.getMachineData(tokenId);
        assertEq(data.machineType, MACHINE_TYPE_1);
        assertEq(data.machineName, MACHINE_NAME_1);
        assertEq(data.apiKeyId, API_KEY_1);
        assertEq(data.createdAt, block.timestamp);
    }

    /// @dev Test that the base URI is set correctly.
    function testBaseURI() public {
        vm.prank(owner);
        uint256 tokenId = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);

        assertEq(tokenId, 1);
        assertEq(omMachineIdentity.ownerOf(tokenId), addr1);
        assertEq(omMachineIdentity.tokenURI(1), "https://api.openmind.org/metadata/machine/1");
    }

    /// @dev Test that minting beyond max supply reverts.
    function testMintBeyondMaxSupplyReverts() public {
        vm.startPrank(owner);

        // Mint to 100 different addresses to reach max supply
        for (uint256 i = 1; i <= 100; i++) {
            address recipient = address(uint160(i + 1000)); // Generate unique addresses
            omMachineIdentity.mint(recipient, MACHINE_TYPE_1, string(abi.encodePacked("machine_", i)), string(abi.encodePacked("api_key_", i)));
        }

        // Try to mint one more, should revert
        vm.expectRevert(OMMachineIdentity.MaxSupplyExceeded.selector);
        omMachineIdentity.mint(address(0x2000), MACHINE_TYPE_1, "overflow_machine", "api_key_overflow");
        vm.stopPrank();
    }

    /// @dev Test that non-owner cannot mint a token.
    function testNonOwnerCannotMint() public {
        vm.prank(addr1);
        vm.expectRevert();
        omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);
    }

    /// @dev Test the batch minting functionality.
    function testBatchMint() public {
        address[] memory recipients = new address[](3);
        recipients[0] = addr1;
        recipients[1] = addr2;
        recipients[2] = addr3;

        string[] memory machineTypes = new string[](3);
        machineTypes[0] = MACHINE_TYPE_1;
        machineTypes[1] = MACHINE_TYPE_2;
        machineTypes[2] = MACHINE_TYPE_3;

        string[] memory machineNames = new string[](3);
        machineNames[0] = MACHINE_NAME_1;
        machineNames[1] = MACHINE_NAME_2;
        machineNames[2] = MACHINE_NAME_3;

        string[] memory apiKeys = new string[](3);
        apiKeys[0] = API_KEY_1;
        apiKeys[1] = API_KEY_2;
        apiKeys[2] = API_KEY_3;

        vm.prank(owner);
        omMachineIdentity.batchMint(recipients, machineTypes, machineNames, apiKeys);

        // Check ownership
        assertEq(omMachineIdentity.ownerOf(1), addr1);
        assertEq(omMachineIdentity.ownerOf(2), addr2);
        assertEq(omMachineIdentity.ownerOf(3), addr3);

        // Check machine data
        OMMachineIdentity.MachineData memory data1 = omMachineIdentity.getMachineData(1);
        assertEq(data1.machineType, MACHINE_TYPE_1);
        assertEq(data1.machineName, MACHINE_NAME_1);
        assertEq(data1.apiKeyId, API_KEY_1);

        OMMachineIdentity.MachineData memory data2 = omMachineIdentity.getMachineData(2);
        assertEq(data2.machineType, MACHINE_TYPE_2);
        assertEq(data2.machineName, MACHINE_NAME_2);
        assertEq(data2.apiKeyId, API_KEY_2);

        OMMachineIdentity.MachineData memory data3 = omMachineIdentity.getMachineData(3);
        assertEq(data3.machineType, MACHINE_TYPE_3);
        assertEq(data3.machineName, MACHINE_NAME_3);
        assertEq(data3.apiKeyId, API_KEY_3);
    }

    /// @dev Test that batch mint fails with mismatched array lengths.
    function testBatchMintFailsWithMismatchedArrays() public {
        address[] memory recipients = new address[](2);
        recipients[0] = addr1;
        recipients[1] = addr2;

        string[] memory machineTypes = new string[](3); // Different length
        machineTypes[0] = MACHINE_TYPE_1;
        machineTypes[1] = MACHINE_TYPE_2;
        machineTypes[2] = MACHINE_TYPE_3;

        string[] memory machineNames = new string[](2);
        machineNames[0] = MACHINE_NAME_1;
        machineNames[1] = MACHINE_NAME_2;

        string[] memory apiKeys = new string[](2);
        apiKeys[0] = API_KEY_1;
        apiKeys[1] = API_KEY_2;

        vm.prank(owner);
        vm.expectRevert("Input array lengths must match");
        omMachineIdentity.batchMint(recipients, machineTypes, machineNames, apiKeys);
    }

    /// @dev Test that transfers are disabled.
    function testTransfersDisabled() public {
        vm.prank(owner);
        uint256 tokenId = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);

        vm.prank(addr1);
        vm.expectRevert(OMMachineIdentity.TransfersDisabled.selector);
        omMachineIdentity.transferFrom(addr1, addr2, tokenId);
    }

    /// @dev Test safe transfers are disabled.
    function testSafeTransfersDisabled() public {
        vm.prank(owner);
        uint256 tokenId = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);

        vm.prank(addr1);
        vm.expectRevert(OMMachineIdentity.TransfersDisabled.selector);
        omMachineIdentity.safeTransferFrom(addr1, addr2, tokenId, "");
    }

    /// @dev Test total supply.
    function testTotalSupply() public {
        vm.prank(owner);
        omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);
        vm.prank(owner);
        omMachineIdentity.mint(addr2, MACHINE_TYPE_2, MACHINE_NAME_2, API_KEY_2);
        assertEq(omMachineIdentity.totalSupply(), 2);
    }

    /// @dev Test updateMachineData functionality.
    function testUpdateMachineData() public {
        vm.prank(owner);
        uint256 tokenId = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);

        // Update machine data
        vm.prank(owner);
        omMachineIdentity.updateMachineData(tokenId, MACHINE_TYPE_2, API_KEY_2);

        OMMachineIdentity.MachineData memory data = omMachineIdentity.getMachineData(tokenId);
        assertEq(data.machineType, MACHINE_TYPE_2);
        assertEq(data.machineName, MACHINE_NAME_1); // machine name should remain unchanged
        assertEq(data.apiKeyId, API_KEY_2);
        // createdAt should remain the same
        assertEq(data.createdAt, block.timestamp);
    }

    /// @dev Test that updating machine data for non-existent token reverts.
    function testUpdateMachineDataForNonExistentToken() public {
        vm.prank(owner);
        vm.expectRevert(abi.encodeWithSelector(OMMachineIdentity.TokenDoesNotExist.selector, 999));
        omMachineIdentity.updateMachineData(999, MACHINE_TYPE_1, API_KEY_1);
    }

    /// @dev Test setTokenMetadata functionality.
    function testSetTokenMetadata() public {
        vm.prank(owner);
        uint256 tokenId = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);

        vm.prank(owner);
        omMachineIdentity.setTokenMetadata(tokenId, "region", "us-east-1");

        assertEq(omMachineIdentity.getTokenMetadata(tokenId, "region"), "us-east-1");
    }

    /// @dev Test multiple token metadata entries.
    function testMultipleTokenMetadata() public {
        vm.prank(owner);
        uint256 tokenId = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);

        vm.startPrank(owner);
        omMachineIdentity.setTokenMetadata(tokenId, "region", "us-east-1");
        omMachineIdentity.setTokenMetadata(tokenId, "zone", "zone-a");
        omMachineIdentity.setTokenMetadata(tokenId, "instance_id", "i-1234567890abcdef0");
        vm.stopPrank();

        assertEq(omMachineIdentity.getTokenMetadata(tokenId, "region"), "us-east-1");
        assertEq(omMachineIdentity.getTokenMetadata(tokenId, "zone"), "zone-a");
        assertEq(omMachineIdentity.getTokenMetadata(tokenId, "instance_id"), "i-1234567890abcdef0");
    }

    /// @dev Test that setting metadata for non-existent token reverts.
    function testSetMetadataForNonExistentToken() public {
        vm.prank(owner);
        vm.expectRevert(abi.encodeWithSelector(OMMachineIdentity.TokenDoesNotExist.selector, 999));
        omMachineIdentity.setTokenMetadata(999, "region", "us-east-1");
    }

    /// @dev Test burn functionality.
    function testBurn() public {
        vm.startPrank(owner);
        uint256 tokenId = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);

        omMachineIdentity.burn(tokenId);

        vm.expectRevert(); // Should revert when querying burned token
        omMachineIdentity.ownerOf(tokenId);
        vm.stopPrank();
    }

    /// @dev Test that machine data persists after burn (for historical purposes).
    function testMachineDataPersistsAfterBurn() public {
        vm.startPrank(owner);
        uint256 tokenId = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);

        // Store the timestamp for comparison
        uint256 createdAt = block.timestamp;

        omMachineIdentity.burn(tokenId);

        // Machine data should still be accessible even after burn
        OMMachineIdentity.MachineData memory data = omMachineIdentity.getMachineData(tokenId);
        assertEq(data.machineType, MACHINE_TYPE_1);
        assertEq(data.machineName, MACHINE_NAME_1);
        assertEq(data.apiKeyId, API_KEY_1);
        assertEq(data.createdAt, createdAt);
        vm.stopPrank();
    }

    /// @dev Test setBaseURI functionality.
    function testSetBaseURI() public {
        vm.prank(owner);
        omMachineIdentity.setBaseURI("https://newapi.openmind.org/metadata/machines/");

        vm.prank(owner);
        uint256 tokenId = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);
        assertEq(omMachineIdentity.tokenURI(tokenId), "https://newapi.openmind.org/metadata/machines/1");
    }

    /// @dev Test setMaxSupply functionality.
    function testSetMaxSupply() public {
        vm.prank(owner);
        omMachineIdentity.setMaxSupply(200);
        assertEq(omMachineIdentity.maxSupply(), 200);
    }

    /// @dev Test that max supply cannot be decreased.
    function testCannotDecreaseMaxSupply() public {
        vm.prank(owner);
        vm.expectRevert(OMMachineIdentity.MaxSupplyCannotBeDecreased.selector);
        omMachineIdentity.setMaxSupply(50);
    }

    /// @dev Test that max supply cannot be set to zero.
    function testCannotSetMaxSupplyToZero() public {
        vm.prank(owner);
        vm.expectRevert(OMMachineIdentity.MaxSupplyCannotBeZero.selector);
        omMachineIdentity.setMaxSupply(0);
    }

    /// @dev Test that non-owner cannot update machine data.
    function testNonOwnerCannotUpdateMachineData() public {
        vm.prank(owner);
        uint256 tokenId = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);

        vm.prank(addr1);
        vm.expectRevert();
        omMachineIdentity.updateMachineData(tokenId, MACHINE_TYPE_2, API_KEY_2);
    }

    /// @dev Test that non-owner cannot set token metadata.
    function testNonOwnerCannotSetTokenMetadata() public {
        vm.prank(owner);
        uint256 tokenId = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);

        vm.prank(addr1);
        vm.expectRevert();
        omMachineIdentity.setTokenMetadata(tokenId, "region", "us-east-1");
    }

    /// @dev Test that non-owner cannot burn tokens.
    function testNonOwnerCannotBurn() public {
        vm.prank(owner);
        uint256 tokenId = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);

        vm.prank(addr1);
        vm.expectRevert();
        omMachineIdentity.burn(tokenId);
    }

    /// @dev Test that non-owner cannot set base URI.
    function testNonOwnerCannotSetBaseURI() public {
        vm.prank(addr1);
        vm.expectRevert();
        omMachineIdentity.setBaseURI("https://malicious.com/");
    }

    /// @dev Test that non-owner cannot set max supply.
    function testNonOwnerCannotSetMaxSupply() public {
        vm.prank(addr1);
        vm.expectRevert();
        omMachineIdentity.setMaxSupply(1000);
    }

    /// @dev Test events are emitted correctly for minting.
    function testMintEmitsCorrectEvents() public {
        vm.prank(owner);

        vm.expectEmit(true, true, true, true);
        emit OMMachineIdentity.TokenMinted(addr1, 1, "1", MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);

        omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);
    }

    /// @dev Test events are emitted correctly for metadata updates.
    function testMetadataUpdateEmitsCorrectEvents() public {
        vm.prank(owner);
        uint256 tokenId = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);

        vm.prank(owner);
        vm.expectEmit(true, true, false, true);
        emit OMMachineIdentity.TokenMetadataUpdated(tokenId, "region", "us-east-1");

        omMachineIdentity.setTokenMetadata(tokenId, "region", "us-east-1");
    }

    /// @dev Test events are emitted correctly for machine data updates.
    function testMachineDataUpdateEmitsCorrectEvents() public {
        vm.prank(owner);
        uint256 tokenId = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);

        vm.prank(owner);
        vm.expectEmit(true, false, false, true);
        emit OMMachineIdentity.TokenDataUpdated(
            tokenId,
            keccak256("machineData"),
            abi.encode(MACHINE_TYPE_2, API_KEY_2)
        );

        omMachineIdentity.updateMachineData(tokenId, MACHINE_TYPE_2, API_KEY_2);
    }

    /// @dev Test that contract supports the correct interfaces.
    function testSupportsInterface() public view {
        // ERC721
        assertTrue(omMachineIdentity.supportsInterface(0x80ac58cd));
        // ERC721Metadata
        assertTrue(omMachineIdentity.supportsInterface(0x5b5e139f));
        // ERC165
        assertTrue(omMachineIdentity.supportsInterface(0x01ffc9a7));
    }

    /// @dev Test edge case: getting metadata for non-existent key returns empty string.
    function testGetNonExistentMetadata() public {
        vm.prank(owner);
        uint256 tokenId = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);

        assertEq(omMachineIdentity.getTokenMetadata(tokenId, "nonexistent"), "");
    }

    /// @dev Test edge case: updating metadata to empty string.
    function testSetEmptyMetadata() public {
        vm.prank(owner);
        uint256 tokenId = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);

        vm.prank(owner);
        omMachineIdentity.setTokenMetadata(tokenId, "test", "");

        assertEq(omMachineIdentity.getTokenMetadata(tokenId, "test"), "");
    }
}
