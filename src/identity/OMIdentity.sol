// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/// @title OMIdentity NFT Contract
/// @notice A standard NFT contract for OpenMind Identity tokens
contract OMIdentity is ERC721, ERC721URIStorage, Ownable {
    /// @notice Current token ID counter
    uint256 private _nextTokenId;

    /// @notice Maximum supply of tokens
    uint256 public maxSupply;

    /// @notice Base URI for token metadata
    string private _baseTokenURI;

    /// @notice Events
    event TokenMinted(address indexed to, uint256 indexed tokenId, string tokenURI);
    event BaseURIUpdated(string newBaseURI);
    event MaxSupplyUpdated(uint256 newMaxSupply);

    /// @notice Custom errors
    error MaxSupplyExceeded();
    error MaxSupplyCannotBeZero();
    error MaxSupplyCannotBeDecreased();
    error TransfersDisabled();

    /// @notice Constructor
    /// @param name_ The name of the NFT collection
    /// @param symbol_ The symbol of the NFT collection
    /// @param owner_ The owner of the contract
    constructor(
        string memory name_,
        string memory symbol_,
        address owner_
    ) ERC721(name_, symbol_) Ownable(owner_) {}

    /// @notice Initialize function for proxy deployment
    /// @param baseTokenURI_ The base URI for token metadata
    /// @param maxSupply_ The maximum supply of tokens
    /// @param owner_ The owner of the contract
    function initialize(
        string memory baseTokenURI_,
        uint256 maxSupply_,
        address owner_
    ) external {
        if (maxSupply_ == 0) revert MaxSupplyCannotBeZero();

        _baseTokenURI = baseTokenURI_;
        maxSupply = maxSupply_;
        _nextTokenId = 1;
        _transferOwnership(owner_);
    }

    /// @notice Mint a new token (only owner)
    /// @param to The address to mint the token to
    /// @param uri The URI for the token metadata
    /// @return The token ID of the minted token
    function mint(address to, string memory uri) external onlyOwner returns (uint256) {
        uint256 tokenId = _nextTokenId;

        if (tokenId > maxSupply) {
            revert MaxSupplyExceeded();
        }

        _nextTokenId++;
        _safeMint(to, tokenId);
        _setTokenURI(tokenId, uri);

        emit TokenMinted(to, tokenId, uri);
        return tokenId;
    }

    /// @notice Batch mint tokens
    /// @param to The addresses to mint tokens to
    /// @param uris The URIs for the token metadata
    function batchMint(address[] calldata to, string[] calldata uris) external onlyOwner {
        require(to.length == uris.length, "Arrays length mismatch");

        for (uint256 i = 0; i < to.length; i++) {
            uint256 tokenId = _nextTokenId;

            if (tokenId > maxSupply) {
                revert MaxSupplyExceeded();
            }

            _nextTokenId++;
            _safeMint(to[i], tokenId);
            _setTokenURI(tokenId, uris[i]);

            emit TokenMinted(to[i], tokenId, uris[i]);
        }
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

    /// @notice Update the maximum supply (can only increase)
    /// @param newMaxSupply The new maximum supply
    function setMaxSupply(uint256 newMaxSupply) external onlyOwner {
        if (newMaxSupply == 0) revert MaxSupplyCannotBeZero();
        if (newMaxSupply < maxSupply) revert MaxSupplyCannotBeDecreased();

        maxSupply = newMaxSupply;
        emit MaxSupplyUpdated(newMaxSupply);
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
        override(ERC721, ERC721URIStorage)
        returns (string memory)
    {
        return super.tokenURI(tokenId);
    }

    /// @notice Override to handle both ERC721 and ERC721URIStorage
    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC721, ERC721URIStorage)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }

    /// @notice Burn a token (only owner)
    /// @param tokenId The token ID to burn
    function burn(uint256 tokenId) external onlyOwner {
        _burn(tokenId);
    }

    /// @notice Get the contract version
    /// @return The version string
    function version() external pure returns (string memory) {
        return "v1.0.0";
    }

    /// @notice Override transferFrom to disable transfers
    /// @dev Reverts all transfer attempts
    function transferFrom(address, address, uint256) public pure override(ERC721, IERC721) {
        revert TransfersDisabled();
    }

    /// @notice Override safeTransferFrom with data to disable transfers
    /// @dev Reverts all transfer attempts (this will also disable the 2-parameter version)
    function safeTransferFrom(address, address, uint256, bytes memory) public pure override(ERC721, IERC721) {
        revert TransfersDisabled();
    }
}
