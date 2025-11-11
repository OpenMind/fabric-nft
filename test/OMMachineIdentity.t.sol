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
            owner
        );
    }

    /// @dev Test that the version is set correctly.
    function testVersion() public view {
        assertEq(omMachineIdentity.version(), "v1.3.0");
    }

    /// @dev Test that the owner is set correctly.
    function testOwner() public view {
        assertEq(omMachineIdentity.owner(), owner);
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

    /// @dev Test that machine data is cleaned up after burn.
    function testMachineDataPersistsAfterBurn() public {
        vm.startPrank(owner);
        uint256 tokenId = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);

        omMachineIdentity.burn(tokenId);

        // Machine data should be cleared after burn
        OMMachineIdentity.MachineData memory data = omMachineIdentity.getMachineData(tokenId);
        assertEq(data.machineType, "");
        assertEq(data.machineName, "");
        assertEq(data.apiKeyId, "");
        assertEq(data.createdAt, 0);

        // API key should be available for reuse
        assertFalse(omMachineIdentity.isApiKeyIdUsed(API_KEY_1));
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

    /// @dev Test that each apiKeyId can only have one NFT.
    function testApiKeyIdUniqueness() public {
        vm.startPrank(owner);

        // First mint should succeed
        uint256 tokenId1 = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);
        assertEq(tokenId1, 1);

        // Second mint with same apiKeyId should fail
        vm.expectRevert(abi.encodeWithSelector(OMMachineIdentity.ApiKeyIdAlreadyUsed.selector, API_KEY_1));
        omMachineIdentity.mint(addr2, MACHINE_TYPE_2, MACHINE_NAME_2, API_KEY_1);

        vm.stopPrank();
    }

    /// @dev Test that batch mint fails if any apiKeyId is duplicate.
    function testBatchMintFailsWithDuplicateApiKey() public {
        address[] memory recipients = new address[](2);
        recipients[0] = addr1;
        recipients[1] = addr2;

        string[] memory machineTypes = new string[](2);
        machineTypes[0] = MACHINE_TYPE_1;
        machineTypes[1] = MACHINE_TYPE_2;

        string[] memory machineNames = new string[](2);
        machineNames[0] = MACHINE_NAME_1;
        machineNames[1] = MACHINE_NAME_2;

        string[] memory apiKeys = new string[](2);
        apiKeys[0] = API_KEY_1;
        apiKeys[1] = API_KEY_1; // Duplicate API key

        vm.prank(owner);
        vm.expectRevert(abi.encodeWithSelector(OMMachineIdentity.ApiKeyIdAlreadyUsed.selector, API_KEY_1));
        omMachineIdentity.batchMint(recipients, machineTypes, machineNames, apiKeys);
    }

    /// @dev Test that batch mint fails if apiKeyId already exists.
    function testBatchMintFailsWithExistingApiKey() public {
        vm.prank(owner);
        omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);

        address[] memory recipients = new address[](1);
        recipients[0] = addr2;

        string[] memory machineTypes = new string[](1);
        machineTypes[0] = MACHINE_TYPE_2;

        string[] memory machineNames = new string[](1);
        machineNames[0] = MACHINE_NAME_2;

        string[] memory apiKeys = new string[](1);
        apiKeys[0] = API_KEY_1; // Already used API key

        vm.prank(owner);
        vm.expectRevert(abi.encodeWithSelector(OMMachineIdentity.ApiKeyIdAlreadyUsed.selector, API_KEY_1));
        omMachineIdentity.batchMint(recipients, machineTypes, machineNames, apiKeys);
    }

    /// @dev Test updating machine data with new apiKeyId.
    function testUpdateMachineDataWithNewApiKey() public {
        vm.startPrank(owner);
        uint256 tokenId = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);

        // Update to a new API key should succeed
        omMachineIdentity.updateMachineData(tokenId, MACHINE_TYPE_2, API_KEY_2);

        // Verify the data was updated
        OMMachineIdentity.MachineData memory data = omMachineIdentity.getMachineData(tokenId);
        assertEq(data.apiKeyId, API_KEY_2);

        // Verify the old API key is available
        assertFalse(omMachineIdentity.isApiKeyIdUsed(API_KEY_1));
        // Verify the new API key is used
        assertTrue(omMachineIdentity.isApiKeyIdUsed(API_KEY_2));
        assertEq(omMachineIdentity.getTokenIdByApiKey(API_KEY_2), tokenId);

        vm.stopPrank();
    }

    /// @dev Test updating machine data with existing apiKeyId fails.
    function testUpdateMachineDataWithExistingApiKey() public {
        vm.startPrank(owner);
        uint256 tokenId1 = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);
        omMachineIdentity.mint(addr2, MACHINE_TYPE_2, MACHINE_NAME_2, API_KEY_2);

        // Try to update tokenId1 with API_KEY_2 (already used by tokenId2)
        vm.expectRevert(abi.encodeWithSelector(OMMachineIdentity.ApiKeyIdAlreadyUsed.selector, API_KEY_2));
        omMachineIdentity.updateMachineData(tokenId1, MACHINE_TYPE_2, API_KEY_2);

        vm.stopPrank();
    }

    /// @dev Test updating machine data with same apiKeyId (no change).
    function testUpdateMachineDataWithSameApiKey() public {
        vm.startPrank(owner);
        uint256 tokenId = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);

        // Update with same API key should succeed
        omMachineIdentity.updateMachineData(tokenId, MACHINE_TYPE_2, API_KEY_1);

        // Verify the data was updated
        OMMachineIdentity.MachineData memory data = omMachineIdentity.getMachineData(tokenId);
        assertEq(data.machineType, MACHINE_TYPE_2);
        assertEq(data.apiKeyId, API_KEY_1);

        // API key should still be used by this token
        assertTrue(omMachineIdentity.isApiKeyIdUsed(API_KEY_1));
        assertEq(omMachineIdentity.getTokenIdByApiKey(API_KEY_1), tokenId);

        vm.stopPrank();
    }

    /// @dev Test helper functions for API key management.
    function testApiKeyHelperFunctions() public {
        vm.startPrank(owner);

        // Initially, API key should not be used
        assertFalse(omMachineIdentity.isApiKeyIdUsed(API_KEY_1));
        assertEq(omMachineIdentity.getTokenIdByApiKey(API_KEY_1), 0);

        // After minting, API key should be used
        uint256 tokenId = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);
        assertTrue(omMachineIdentity.isApiKeyIdUsed(API_KEY_1));
        assertEq(omMachineIdentity.getTokenIdByApiKey(API_KEY_1), tokenId);

        // After burning, API key should be available again
        omMachineIdentity.burn(tokenId);
        assertFalse(omMachineIdentity.isApiKeyIdUsed(API_KEY_1));
        assertEq(omMachineIdentity.getTokenIdByApiKey(API_KEY_1), 0);

        vm.stopPrank();
    }

    /// @dev Test that apiKeyId can be reused after burn.
    function testApiKeyReuseAfterBurn() public {
        vm.startPrank(owner);

        // Mint with API_KEY_1
        uint256 tokenId1 = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);
        assertTrue(omMachineIdentity.isApiKeyIdUsed(API_KEY_1));

        // Burn the token
        omMachineIdentity.burn(tokenId1);
        assertFalse(omMachineIdentity.isApiKeyIdUsed(API_KEY_1));

        // Should be able to mint with the same API key again
        uint256 tokenId2 = omMachineIdentity.mint(addr2, MACHINE_TYPE_2, MACHINE_NAME_2, API_KEY_1);
        assertTrue(omMachineIdentity.isApiKeyIdUsed(API_KEY_1));
        assertEq(omMachineIdentity.getTokenIdByApiKey(API_KEY_1), tokenId2);

        vm.stopPrank();
    }

    /// @dev Test batch mint gas optimization: token IDs should be consecutive.
    function testBatchMintTokenIdSequence() public {
        address[] memory recipients = new address[](5);
        recipients[0] = addr1;
        recipients[1] = addr2;
        recipients[2] = addr3;
        recipients[3] = address(0x111);
        recipients[4] = address(0x222);

        string[] memory machineTypes = new string[](5);
        machineTypes[0] = MACHINE_TYPE_1;
        machineTypes[1] = MACHINE_TYPE_2;
        machineTypes[2] = MACHINE_TYPE_3;
        machineTypes[3] = "TYPE_4";
        machineTypes[4] = "TYPE_5";

        string[] memory machineNames = new string[](5);
        machineNames[0] = MACHINE_NAME_1;
        machineNames[1] = MACHINE_NAME_2;
        machineNames[2] = MACHINE_NAME_3;
        machineNames[3] = "machine-04";
        machineNames[4] = "machine-05";

        string[] memory apiKeys = new string[](5);
        apiKeys[0] = API_KEY_1;
        apiKeys[1] = API_KEY_2;
        apiKeys[2] = API_KEY_3;
        apiKeys[3] = "api_key_004";
        apiKeys[4] = "api_key_005";

        vm.prank(owner);
        omMachineIdentity.batchMint(recipients, machineTypes, machineNames, apiKeys);

        // Check that token IDs are consecutive (1, 2, 3, 4, 5)
        assertEq(omMachineIdentity.ownerOf(1), addr1);
        assertEq(omMachineIdentity.ownerOf(2), addr2);
        assertEq(omMachineIdentity.ownerOf(3), addr3);
        assertEq(omMachineIdentity.ownerOf(4), address(0x111));
        assertEq(omMachineIdentity.ownerOf(5), address(0x222));

        // Total supply should be 5
        assertEq(omMachineIdentity.totalSupply(), 5);

        // Check machine data for each token
        for (uint256 i = 1; i <= 5; i++) {
            OMMachineIdentity.MachineData memory data = omMachineIdentity.getMachineData(i);
            assertEq(data.machineType, machineTypes[i - 1]);
            assertEq(data.machineName, machineNames[i - 1]);
            assertEq(data.apiKeyId, apiKeys[i - 1]);
            assertTrue(omMachineIdentity.isApiKeyIdUsed(apiKeys[i - 1]));
            assertEq(omMachineIdentity.getTokenIdByApiKey(apiKeys[i - 1]), i);
        }
    }

    /// @dev Test batch mint after individual mint maintains correct token ID sequence.
    function testBatchMintAfterIndividualMint() public {
        // First mint individual token
        vm.prank(owner);
        uint256 firstTokenId = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);
        assertEq(firstTokenId, 1);
        assertEq(omMachineIdentity.totalSupply(), 1);

        // Then batch mint
        address[] memory recipients = new address[](3);
        recipients[0] = addr2;
        recipients[1] = addr3;
        recipients[2] = address(0x111);

        string[] memory machineTypes = new string[](3);
        machineTypes[0] = MACHINE_TYPE_2;
        machineTypes[1] = MACHINE_TYPE_3;
        machineTypes[2] = "TYPE_4";

        string[] memory machineNames = new string[](3);
        machineNames[0] = MACHINE_NAME_2;
        machineNames[1] = MACHINE_NAME_3;
        machineNames[2] = "machine-04";

        string[] memory apiKeys = new string[](3);
        apiKeys[0] = API_KEY_2;
        apiKeys[1] = API_KEY_3;
        apiKeys[2] = "api_key_004";

        vm.prank(owner);
        omMachineIdentity.batchMint(recipients, machineTypes, machineNames, apiKeys);

        // Check that token IDs continue from where individual mint left off
        assertEq(omMachineIdentity.ownerOf(1), addr1);
        assertEq(omMachineIdentity.ownerOf(2), addr2);
        assertEq(omMachineIdentity.ownerOf(3), addr3);
        assertEq(omMachineIdentity.ownerOf(4), address(0x111));

        // Total supply should be 4
        assertEq(omMachineIdentity.totalSupply(), 4);

        // Verify machine data for all tokens
        OMMachineIdentity.MachineData memory data1 = omMachineIdentity.getMachineData(1);
        assertEq(data1.apiKeyId, API_KEY_1);

        OMMachineIdentity.MachineData memory data2 = omMachineIdentity.getMachineData(2);
        assertEq(data2.apiKeyId, API_KEY_2);

        OMMachineIdentity.MachineData memory data3 = omMachineIdentity.getMachineData(3);
        assertEq(data3.apiKeyId, API_KEY_3);

        OMMachineIdentity.MachineData memory data4 = omMachineIdentity.getMachineData(4);
        assertEq(data4.apiKeyId, "api_key_004");
    }

    /// @dev Test that batch mint with empty array works correctly.
    function testBatchMintEmptyArray() public {
        address[] memory recipients = new address[](0);
        string[] memory machineTypes = new string[](0);
        string[] memory machineNames = new string[](0);
        string[] memory apiKeys = new string[](0);

        vm.prank(owner);
        omMachineIdentity.batchMint(recipients, machineTypes, machineNames, apiKeys);

        // No tokens should be minted
        assertEq(omMachineIdentity.totalSupply(), 0);
    }

    /// @dev Test multiple batch mints maintain correct token ID sequence.
    function testMultipleBatchMints() public {
        // First batch mint
        address[] memory firstBatch = new address[](2);
        firstBatch[0] = addr1;
        firstBatch[1] = addr2;

        string[] memory firstMachineTypes = new string[](2);
        firstMachineTypes[0] = MACHINE_TYPE_1;
        firstMachineTypes[1] = MACHINE_TYPE_2;

        string[] memory firstMachineNames = new string[](2);
        firstMachineNames[0] = MACHINE_NAME_1;
        firstMachineNames[1] = MACHINE_NAME_2;

        string[] memory firstApiKeys = new string[](2);
        firstApiKeys[0] = API_KEY_1;
        firstApiKeys[1] = API_KEY_2;

        vm.prank(owner);
        omMachineIdentity.batchMint(firstBatch, firstMachineTypes, firstMachineNames, firstApiKeys);

        assertEq(omMachineIdentity.totalSupply(), 2);
        assertEq(omMachineIdentity.ownerOf(1), addr1);
        assertEq(omMachineIdentity.ownerOf(2), addr2);

        // Second batch mint
        address[] memory secondBatch = new address[](3);
        secondBatch[0] = addr3;
        secondBatch[1] = address(0x111);
        secondBatch[2] = address(0x222);

        string[] memory secondMachineTypes = new string[](3);
        secondMachineTypes[0] = MACHINE_TYPE_3;
        secondMachineTypes[1] = "TYPE_4";
        secondMachineTypes[2] = "TYPE_5";

        string[] memory secondMachineNames = new string[](3);
        secondMachineNames[0] = MACHINE_NAME_3;
        secondMachineNames[1] = "machine-04";
        secondMachineNames[2] = "machine-05";

        string[] memory secondApiKeys = new string[](3);
        secondApiKeys[0] = API_KEY_3;
        secondApiKeys[1] = "api_key_004";
        secondApiKeys[2] = "api_key_005";

        vm.prank(owner);
        omMachineIdentity.batchMint(secondBatch, secondMachineTypes, secondMachineNames, secondApiKeys);

        assertEq(omMachineIdentity.totalSupply(), 5);
        assertEq(omMachineIdentity.ownerOf(3), addr3);
        assertEq(omMachineIdentity.ownerOf(4), address(0x111));
        assertEq(omMachineIdentity.ownerOf(5), address(0x222));

        // Verify machine data for all tokens
        for (uint256 i = 1; i <= 5; i++) {
            OMMachineIdentity.MachineData memory data = omMachineIdentity.getMachineData(i);
            assertTrue(bytes(data.apiKeyId).length > 0);
            assertTrue(omMachineIdentity.isApiKeyIdUsed(data.apiKeyId));
            assertEq(omMachineIdentity.getTokenIdByApiKey(data.apiKeyId), i);
        }
    }

    /// @dev Test batch mint state consistency after failure due to duplicate API key.
    function testBatchMintFailureStateConsistency() public {
        // Create arrays with duplicate API key in the middle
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
        apiKeys[1] = API_KEY_1; // Duplicate API key - will cause failure
        apiKeys[2] = API_KEY_3;

        vm.prank(owner);
        vm.expectRevert(abi.encodeWithSelector(OMMachineIdentity.ApiKeyIdAlreadyUsed.selector, API_KEY_1));
        omMachineIdentity.batchMint(recipients, machineTypes, machineNames, apiKeys);

        // State should be unchanged after failed batch mint
        assertEq(omMachineIdentity.totalSupply(), 0);
        assertFalse(omMachineIdentity.isApiKeyIdUsed(API_KEY_1));
        assertFalse(omMachineIdentity.isApiKeyIdUsed(API_KEY_3));

        // No tokens should exist
        vm.expectRevert();
        omMachineIdentity.ownerOf(1);
    }

    /// @dev Test batch mint state consistency after failure due to existing API key.
    function testBatchMintFailureWithExistingApiKey() public {
        // First mint a token with API_KEY_1
        vm.prank(owner);
        omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);
        assertEq(omMachineIdentity.totalSupply(), 1);

        // Try to batch mint with API_KEY_1 again
        address[] memory recipients = new address[](2);
        recipients[0] = addr2;
        recipients[1] = addr3;

        string[] memory machineTypes = new string[](2);
        machineTypes[0] = MACHINE_TYPE_2;
        machineTypes[1] = MACHINE_TYPE_3;

        string[] memory machineNames = new string[](2);
        machineNames[0] = MACHINE_NAME_2;
        machineNames[1] = MACHINE_NAME_3;

        string[] memory apiKeys = new string[](2);
        apiKeys[0] = API_KEY_1; // Already used - will cause failure
        apiKeys[1] = API_KEY_2;

        vm.prank(owner);
        vm.expectRevert(abi.encodeWithSelector(OMMachineIdentity.ApiKeyIdAlreadyUsed.selector, API_KEY_1));
        omMachineIdentity.batchMint(recipients, machineTypes, machineNames, apiKeys);

        // State should be unchanged after failed batch mint
        assertEq(omMachineIdentity.totalSupply(), 1);
        assertTrue(omMachineIdentity.isApiKeyIdUsed(API_KEY_1));
        assertFalse(omMachineIdentity.isApiKeyIdUsed(API_KEY_2));
        assertEq(omMachineIdentity.getTokenIdByApiKey(API_KEY_1), 1);

        // Only token 1 should exist
        assertEq(omMachineIdentity.ownerOf(1), addr1);

        // Token 2 should not exist
        vm.expectRevert();
        omMachineIdentity.ownerOf(2);
    }

    /// @dev Test string length validation - machine_type too long
    function testStringLengthValidationMachineTypeTooLong() public {
        vm.prank(owner);

        // Create a string that exceeds MAX_MACHINE_TYPE_LENGTH (64)
        string memory longMachineType = "ThisIsAReallyLongMachineTypeStringThatExceedsTheMaximumAllowedLength";

        vm.expectRevert(abi.encodeWithSelector(
            OMMachineIdentity.StringTooLong.selector,
            "machine_type",
            64
        ));
        omMachineIdentity.mint(addr1, longMachineType, MACHINE_NAME_1, API_KEY_1);
    }

    /// @dev Test string length validation - machine_name too long
    function testStringLengthValidationMachineNameTooLong() public {
        vm.prank(owner);

        // Create a string that exceeds MAX_MACHINE_NAME_LENGTH (64)
        string memory longMachineName = "this-is-a-really-long-machine-name-that-exceeds-the-maximum-allowed-length";

        vm.expectRevert(abi.encodeWithSelector(
            OMMachineIdentity.StringTooLong.selector,
            "machine_name",
            64
        ));
        omMachineIdentity.mint(addr1, MACHINE_TYPE_1, longMachineName, API_KEY_1);
    }

    /// @dev Test string length validation - api_key_id too long
    function testStringLengthValidationApiKeyTooLong() public {
        vm.prank(owner);

        // Create a string that exceeds MAX_API_KEY_ID_LENGTH (128)
        string memory longApiKey = "api_key_ThisIsAReallyLongApiKeyStringThatExceedsTheMaximumAllowedLengthof128CharactersAndShouldCauseTheTransactionToRevertWithStringTooLongError";

        vm.expectRevert(abi.encodeWithSelector(
            OMMachineIdentity.StringTooLong.selector,
            "api_key_id",
            128
        ));
        omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, longApiKey);
    }

    /// @dev Test string length validation - valid max length strings should succeed
    function testStringLengthValidationMaxLengthStringsSucceed() public {
        vm.prank(owner);

        // Create strings exactly at max length
        string memory maxMachineType = "1234567890123456789012345678901234567890123456789012345678901234"; // 64 chars
        string memory maxMachineName = "1234567890123456789012345678901234567890123456789012345678901234"; // 64 chars
        string memory maxApiKey = "12345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678"; // 128 chars

        uint256 tokenId = omMachineIdentity.mint(addr1, maxMachineType, maxMachineName, maxApiKey);

        // Verify the data was stored correctly
        OMMachineIdentity.MachineData memory data = omMachineIdentity.getMachineData(tokenId);
        assertEq(data.machineType, maxMachineType);
        assertEq(data.machineName, maxMachineName);
        assertEq(data.apiKeyId, maxApiKey);
    }

    /// @dev Test string length validation in batchMint - machine_type too long
    function testBatchMintStringLengthValidationMachineTypeTooLong() public {
        vm.prank(owner);

        address[] memory recipients = new address[](1);
        recipients[0] = addr1;

        string[] memory machineTypes = new string[](1);
        machineTypes[0] = "ThisIsAReallyLongMachineTypeStringThatExceedsTheMaximumAllowedLength"; // > 64 chars

        string[] memory machineNames = new string[](1);
        machineNames[0] = MACHINE_NAME_1;

        string[] memory apiKeys = new string[](1);
        apiKeys[0] = API_KEY_1;

        vm.expectRevert(abi.encodeWithSelector(
            OMMachineIdentity.StringTooLong.selector,
            "machine_type",
            64
        ));
        omMachineIdentity.batchMint(recipients, machineTypes, machineNames, apiKeys);
    }

    /// @dev Test string length validation in updateMachineData
    function testUpdateMachineDataStringLengthValidation() public {
        vm.startPrank(owner);

        // First mint a valid token
        uint256 tokenId = omMachineIdentity.mint(addr1, MACHINE_TYPE_1, MACHINE_NAME_1, API_KEY_1);

        // Try to update with too long machine_type
        string memory longMachineType = "ThisIsAReallyLongMachineTypeStringThatExceedsTheMaximumAllowedLength";

        vm.expectRevert(abi.encodeWithSelector(
            OMMachineIdentity.StringTooLong.selector,
            "machine_type",
            64
        ));
        omMachineIdentity.updateMachineData(tokenId, longMachineType, API_KEY_2);

        // Try to update with too long api_key_id
        string memory longApiKey = "api_key_ThisIsAReallyLongApiKeyStringThatExceedsTheMaximumAllowedLengthof128CharactersAndShouldCauseTheTransactionToRevertWithStringTooLongError";

        vm.expectRevert(abi.encodeWithSelector(
            OMMachineIdentity.StringTooLong.selector,
            "api_key_id",
            128
        ));
        omMachineIdentity.updateMachineData(tokenId, MACHINE_TYPE_2, longApiKey);

        vm.stopPrank();
    }

    /// @dev Test that constants match expected values
    function testStringLengthConstants() public view {
        assertEq(omMachineIdentity.MAX_MACHINE_TYPE_LENGTH(), 64);
        assertEq(omMachineIdentity.MAX_MACHINE_NAME_LENGTH(), 64);
        assertEq(omMachineIdentity.MAX_API_KEY_ID_LENGTH(), 128);
    }
}
