// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

// Testing utilities
import "forge-std/Test.sol";

// Target contract
import { Proxy } from "src/universal/Proxy.sol";
import { OMIdentity } from "src/identity/OMIdentity.sol";

contract OMIdentityTest is Test {
    OMIdentity public omIdentity;
    Proxy public proxy;

    address public owner = address(0x123);
    address public addr1 = address(0x456);

    function setUp() public {
        proxy = new Proxy({ _admin: owner });
        omIdentity = new OMIdentity(
            "OpenMind Indentity",
            "OMI",
            address(this)
        );

        vm.prank(owner);
        proxy.upgradeTo(address(omIdentity));

        omIdentity = OMIdentity(address(proxy));
        omIdentity.initialize(
            "https://api.openmind.org/metadata/human-operator/",
            10,
            owner
        );
    }

    /// @dev Test that the version is set correctly.
    function testVersion() public view {
        assertEq(omIdentity.version(), "v1.0.0");
    }

    /// @dev Test that the owner is set correctly.
    function testOwner() public view {
        assertEq(omIdentity.owner(), owner);
    }

    /// @dev Test that the max supply is set correctly.
    function testMaxSupply() public view {
        assertEq(omIdentity.maxSupply(), 10);
    }

    /// @dev Test that the owner can mint a token.
    function testOwnerCanMint() public {
        vm.prank(owner);
        uint256 tokenId = omIdentity.mint(addr1, "1");
        assertEq(tokenId, 1);
        assertEq(omIdentity.ownerOf(tokenId), addr1);
    }

    /// @dev Test that the base URI is set correctly.
    function testBaseURI() public {
        vm.prank(owner);
        uint256 tokenId = omIdentity.mint(addr1, "1");
        assertEq(tokenId, 1);
        assertEq(omIdentity.ownerOf(tokenId), addr1);
        assertEq(omIdentity.tokenURI(1), "https://api.openmind.org/metadata/human-operator/1");
    }

    /// @dev Test that minting beyond max supply reverts.
    function testMintBeyondMaxSupplyReverts() public {
        vm.startPrank(owner);
        for (uint256 i = 1; i <= 10; i++) {
            omIdentity.mint(addr1, vm.toString(i));
        }
        vm.expectRevert(OMIdentity.MaxSupplyExceeded.selector);
        omIdentity.mint(addr1, "11");
        vm.stopPrank();
    }

    /// @dev Test that non-owner cannot mint a token.
    function testNonOwnerCannotMint() public {
        vm.prank(addr1);
        vm.expectRevert();
        omIdentity.mint(addr1, "1");
    }

    /// @dev Test the batch minting functionality.
    function testBatchMint() public {
        address[] memory recipients = new address[](3);
        string[] memory uris = new string[](3);
        recipients[0] = addr1;
        recipients[1] = address(0x789);
        recipients[2] = address(0xABC);
        uris[0] = "1";
        uris[1] = "2";
        uris[2] = "3";
        vm.prank(owner);
        omIdentity.batchMint(recipients, uris);
        assertEq(omIdentity.ownerOf(1), addr1);
        assertEq(omIdentity.ownerOf(2), address(0x789));
        assertEq(omIdentity.ownerOf(3), address(0xABC));
    }

    /// @dev Test that transfers are disabled.
    function testTransfersDisabled() public {
        vm.prank(owner);
        uint256 tokenId = omIdentity.mint(addr1, "1");
        vm.prank(addr1);
        vm.expectRevert(OMIdentity.TransfersDisabled.selector);
        omIdentity.transferFrom(addr1, address(0x789), tokenId);
    }

    /// @dev Test total supply.
    function testTotalSupply() public {
        vm.prank(owner);
        omIdentity.mint(addr1, "1");
        vm.prank(owner);
        omIdentity.mint(addr1, "2");
        assertEq(omIdentity.totalSupply(), 2);
    }
}
