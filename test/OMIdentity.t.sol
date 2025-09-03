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
    address public addr2 = address(0x789);
    address public addr3 = address(0xABC);

    function setUp() public {
        proxy = new Proxy({ _admin: owner });
        omIdentity = new OMIdentity();

        vm.prank(owner);
        proxy.upgradeTo(address(omIdentity));

        omIdentity = OMIdentity(address(proxy));
        omIdentity.initialize(
            "OpenMind Identity",
            "OMI",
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
        uint256 tokenId = omIdentity.mint(addr1);
        assertEq(tokenId, 1);
        assertEq(omIdentity.ownerOf(tokenId), addr1);
        assertTrue(omIdentity.hasNFT(addr1));
    }

    /// @dev Test that the base URI is set correctly.
    function testBaseURI() public {
        vm.prank(owner);
        uint256 tokenId = omIdentity.mint(addr1);
        assertEq(tokenId, 1);
        assertEq(omIdentity.ownerOf(tokenId), addr1);
        assertEq(omIdentity.tokenURI(1), "https://api.openmind.org/metadata/human-operator/1");
    }

    /// @dev Test that minting beyond max supply reverts.
    function testMintBeyondMaxSupplyReverts() public {
        vm.startPrank(owner);

        // Mint to 10 different addresses to reach max supply
        for (uint256 i = 1; i <= 10; i++) {
            address recipient = address(uint160(i + 1000)); // Generate unique addresses
            omIdentity.mint(recipient);
        }

        // Try to mint one more, should revert
        vm.expectRevert(OMIdentity.MaxSupplyExceeded.selector);
        omIdentity.mint(address(0x2000));
        vm.stopPrank();
    }

    /// @dev Test that non-owner cannot mint a token.
    function testNonOwnerCannotMint() public {
        vm.prank(addr1);
        vm.expectRevert();
        omIdentity.mint(addr1);
    }

    /// @dev Test the batch minting functionality.
    function testBatchMint() public {
        address[] memory recipients = new address[](3);
        recipients[0] = addr1;
        recipients[1] = addr2;
        recipients[2] = addr3;

        vm.prank(owner);
        omIdentity.batchMint(recipients);

        assertEq(omIdentity.ownerOf(1), addr1);
        assertEq(omIdentity.ownerOf(2), addr2);
        assertEq(omIdentity.ownerOf(3), addr3);
        assertTrue(omIdentity.hasNFT(addr1));
        assertTrue(omIdentity.hasNFT(addr2));
        assertTrue(omIdentity.hasNFT(addr3));
    }

    /// @dev Test that transfers are disabled.
    function testTransfersDisabled() public {
        vm.prank(owner);
        uint256 tokenId = omIdentity.mint(addr1);

        vm.prank(addr1);
        vm.expectRevert(OMIdentity.TransfersDisabled.selector);
        omIdentity.transferFrom(addr1, addr2, tokenId);
    }

    /// @dev Test total supply.
    function testTotalSupply() public {
        vm.prank(owner);
        omIdentity.mint(addr1);
        vm.prank(owner);
        omIdentity.mint(addr2);
        assertEq(omIdentity.totalSupply(), 2);
    }

    /// @dev Test that an address cannot mint twice.
    function testCannotMintTwiceToSameAddress() public {
        vm.startPrank(owner);
        omIdentity.mint(addr1);

        vm.expectRevert(abi.encodeWithSelector(OMIdentity.AddressAlreadyHasNFT.selector, addr1));
        omIdentity.mint(addr1);
        vm.stopPrank();
    }

    /// @dev Test hasNFT function.
    function testHasNFT() public {
        assertFalse(omIdentity.hasNFT(addr1));

        vm.prank(owner);
        omIdentity.mint(addr1);

        assertTrue(omIdentity.hasNFT(addr1));
        assertFalse(omIdentity.hasNFT(addr2));
    }

    /// @dev Test batch mint fails if any address already has NFT.
    function testBatchMintFailsIfAddressAlreadyHasNFT() public {
        vm.prank(owner);
        omIdentity.mint(addr1); // addr1 now has an NFT

        address[] memory recipients = new address[](2);
        recipients[0] = addr1; // This should cause revert
        recipients[1] = addr2;

        vm.prank(owner);
        vm.expectRevert(abi.encodeWithSelector(OMIdentity.AddressAlreadyHasNFT.selector, addr1));
        omIdentity.batchMint(recipients);
    }

    /// @dev Test burn functionality.
    function testBurn() public {
        vm.startPrank(owner);
        uint256 tokenId = omIdentity.mint(addr1);
        assertTrue(omIdentity.hasNFT(addr1));

        omIdentity.burn(tokenId);
        assertFalse(omIdentity.hasNFT(addr1));

        vm.expectRevert(); // Should revert when querying burned token
        omIdentity.ownerOf(tokenId);
        vm.stopPrank();
    }

    /// @dev Test that after burning, the same address can mint again.
    function testCanMintAfterBurn() public {
        vm.startPrank(owner);
        uint256 tokenId = omIdentity.mint(addr1);
        assertTrue(omIdentity.hasNFT(addr1));

        omIdentity.burn(tokenId);
        assertFalse(omIdentity.hasNFT(addr1));

        // Should be able to mint again after burning
        uint256 newTokenId = omIdentity.mint(addr1);
        assertTrue(omIdentity.hasNFT(addr1));
        assertEq(omIdentity.ownerOf(newTokenId), addr1);
        vm.stopPrank();
    }

    /// @dev Test setBaseURI functionality.
    function testSetBaseURI() public {
        vm.prank(owner);
        omIdentity.setBaseURI("https://newapi.openmind.org/metadata/");

        vm.prank(owner);
        uint256 tokenId = omIdentity.mint(addr1);
        assertEq(omIdentity.tokenURI(tokenId), "https://newapi.openmind.org/metadata/1");
    }

    /// @dev Test setMaxSupply functionality.
    function testSetMaxSupply() public {
        vm.prank(owner);
        omIdentity.setMaxSupply(20);
        assertEq(omIdentity.maxSupply(), 20);
    }

    /// @dev Test that max supply cannot be decreased.
    function testCannotDecreaseMaxSupply() public {
        vm.prank(owner);
        vm.expectRevert(OMIdentity.MaxSupplyCannotBeDecreased.selector);
        omIdentity.setMaxSupply(5);
    }

    /// @dev Test that max supply cannot be set to zero.
    function testCannotSetMaxSupplyToZero() public {
        vm.prank(owner);
        vm.expectRevert(OMIdentity.MaxSupplyCannotBeZero.selector);
        omIdentity.setMaxSupply(0);
    }
}
