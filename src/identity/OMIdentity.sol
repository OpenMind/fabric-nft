// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import "@openzeppelin-upgradeable/contracts/token/ERC721/ERC721Upgradeable.sol";
import "@openzeppelin-upgradeable/contracts/token/ERC721/extensions/ERC721URIStorageUpgradeable.sol";
import "@openzeppelin-upgradeable/contracts/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts/utils/Strings.sol";

/// @title OMIdentity NFT Contract
/// @notice A standard NFT contract for OpenMind Identity tokens
contract OMIdentity is ERC721Upgradeable, ERC721URIStorageUpgradeable, OwnableUpgradeable {
    /// @notice Current token ID counter
    uint256 private _nextTokenId;

    /// @notice Maximum supply of tokens
    uint256 private _deprecated_maxSupply;

    /// @notice Base URI for token metadata
    string private _baseTokenURI;

    /// @notice Mapping to track if an address already has an NFT
    mapping(address => bool) private _hasNFT;

    /// @notice Events
    event TokenMinted(address indexed to, uint256 indexed tokenId, string tokenURI);
    event BaseURIUpdated(string newBaseURI);

    /// @notice Custom errors
    error TransfersDisabled();
    error AddressAlreadyHasNFT(address account);

    /// @notice Constructor - disabled for upgradeable contracts
    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    /// @notice Initialize function for proxy deployment
    /// @param name_ The name of the NFT collection
    /// @param symbol_ The symbol of the NFT collection
    /// @param baseTokenURI_ The base URI for token metadata
    /// @param owner_ The owner of the contract
    function initialize(
        string memory name_,
        string memory symbol_,
        string memory baseTokenURI_,
        address owner_
    ) external initializer {
        __ERC721_init(name_, symbol_);
        __ERC721URIStorage_init();
        __Ownable_init(owner_);

        _baseTokenURI = baseTokenURI_;
        _nextTokenId = 1;
    }

    /// @notice Mint a new token (only owner)
    /// @param to The address to mint the token to
    /// @return The token ID of the minted token
    function mint(address to) external onlyOwner returns (uint256) {
        if (_hasNFT[to]) {
            revert AddressAlreadyHasNFT(to);
        }

        uint256 tokenId = _nextTokenId;

        _nextTokenId++;
        _hasNFT[to] = true;
        _safeMint(to, tokenId);
        _setTokenURI(tokenId, Strings.toString(tokenId));

        emit TokenMinted(to, tokenId, Strings.toString(tokenId));
        return tokenId;
    }

    /// @notice Batch mint tokens
    /// @param to The addresses to mint tokens to
    function batchMint(address[] calldata to) external onlyOwner {
        uint256 startId = _nextTokenId;

        for (uint256 i = 0; i < to.length; i++) {
            if (_hasNFT[to[i]]) {
                revert AddressAlreadyHasNFT(to[i]);
            }

            uint256 tokenId = startId + i;

            _hasNFT[to[i]] = true;
            _safeMint(to[i], tokenId);
            _setTokenURI(tokenId, Strings.toString(tokenId));

            emit TokenMinted(to[i], tokenId, Strings.toString(tokenId));
        }

        _nextTokenId = startId + to.length;
    }

    /// @notice Get the total number of tokens minted
    /// @return The total supply
    function totalSupply() external view returns (uint256) {
        return _nextTokenId - 1;
    }

    /// @notice Set the base URI for token metadata
    /// @param baseTokenURI_ The new base URI
    function setBaseURI(string memory baseTokenURI_) external onlyOwner {
        _baseTokenURI = baseTokenURI_;
        emit BaseURIUpdated(baseTokenURI_);
    }

    /// @notice Get the base URI
    /// @return The base URI
    function _baseURI() internal view override returns (string memory) {
        return _baseTokenURI;
    }

    /// @notice Override to handle both ERC721 and ERC721URIStorage
    function tokenURI(uint256 tokenId)
        public
        view
        override(ERC721Upgradeable, ERC721URIStorageUpgradeable)
        returns (string memory)
    {
        return super.tokenURI(tokenId);
    }

    /// @notice Override to handle both ERC721 and ERC721URIStorage
    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC721Upgradeable, ERC721URIStorageUpgradeable)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }

    /// @notice Burn a token (only owner)
    /// @param tokenId The token ID to burn
    function burn(uint256 tokenId) external onlyOwner {
        address owner = ownerOf(tokenId);
        _hasNFT[owner] = false;
        _burn(tokenId);
    }

    /// @notice Get the contract version
    /// @return The version string
    function version() external pure returns (string memory) {
        return "v1.1.0";
    }

    /// @notice Check if an address already has an NFT
    /// @param account The address to check
    /// @return True if the address has an NFT, false otherwise
    function hasNFT(address account) external view returns (bool) {
        return _hasNFT[account];
    }

    /// @notice Override transferFrom to disable transfers (except minting)
    function transferFrom(address from, address to, uint256 tokenId) public override(ERC721Upgradeable, IERC721) {
        if (from == address(0)) {
            super.transferFrom(from, to, tokenId);
            return;
        }
        revert TransfersDisabled();
    }

    /// @notice Override safeTransferFrom to disable transfers (except minting)
    function safeTransferFrom(address from, address to, uint256 tokenId, bytes memory data) public override(ERC721Upgradeable, IERC721) {
        if (from == address(0)) {
            super.safeTransferFrom(from, to, tokenId, data);
            return;
        }
        revert TransfersDisabled();
    }
}
