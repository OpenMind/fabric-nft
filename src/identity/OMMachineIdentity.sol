// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import "@openzeppelin-upgradeable/contracts/token/ERC721/ERC721Upgradeable.sol";
import "@openzeppelin-upgradeable/contracts/token/ERC721/extensions/ERC721URIStorageUpgradeable.sol";
import "@openzeppelin-upgradeable/contracts/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts/utils/Strings.sol";

/// @title OMMachineIdentity NFT Contract
/// @notice A standard NFT contract for OpenMind Identity tokens
contract OMMachineIdentity is ERC721Upgradeable, ERC721URIStorageUpgradeable, OwnableUpgradeable {
    /// @notice Maximum allowed string lengths
    uint256 public constant MAX_MACHINE_TYPE_LENGTH = 64;
    uint256 public constant MAX_MACHINE_NAME_LENGTH = 64;
    uint256 public constant MAX_API_KEY_ID_LENGTH = 128;

    /// @notice Current token ID counter
    uint256 private _nextTokenId;

    /// @notice Maximum supply of tokens
    uint256 private _deprecated_maxSupply;

    /// @notice Base URI for token metadata
    string private _baseTokenURI;

    /// @notice Structured machine data for each token
    struct MachineData {
        string machineType;
        string machineName;
        string apiKeyId;
        uint256 createdAt;
    }

    /// @notice Mapping from token ID to machine data
    mapping(uint256 => MachineData) public machineData;

    /// @notice Mapping from apiKeyId to token ID
    mapping(string => uint256) public apiKeyToTokenId;

    /// @notice Additional metadata for tokens (extensible key-value pairs)
    mapping(uint256 => mapping(string => string)) public tokenMetadata;

    /// @notice Events
    event TokenMinted(
        address indexed to,
        uint256 indexed tokenId,
        string tokenURI,
        string machine_type,
        string machine_name,
        string api_key_id
    );
    event BaseURIUpdated(string newBaseURI);
    event MaxSupplyUpdated(uint256 newMaxSupply);
    event TokenDataUpdated(
        uint256 indexed tokenId,
        bytes32 indexed fieldName,
        bytes fieldValue
    );
    event TokenMetadataUpdated(
        uint256 indexed tokenId,
        string key,
        string value
    );

    /// @notice Custom errors
    error MaxSupplyExceeded();
    error MaxSupplyCannotBeZero();
    error MaxSupplyCannotBeDecreased();
    error TransfersDisabled();
    error AddressAlreadyHasNFT(address account);
    error TokenDoesNotExist(uint256 tokenId);
    error ApiKeyIdAlreadyUsed(string apiKeyId);
    error StringTooLong(string fieldName, uint256 maxLength);

    /// @notice Constructor - disabled for upgradeable contracts
    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    /// @notice Validate string lengths to prevent DoS attacks
    /// @param machine_type The machine type string
    /// @param machine_name The machine name string
    /// @param api_key_id The API key ID string
    function _validateStringLengths(
        string memory machine_type,
        string memory machine_name,
        string memory api_key_id
    ) private pure {
        if (bytes(machine_type).length > MAX_MACHINE_TYPE_LENGTH) {
            revert StringTooLong("machine_type", MAX_MACHINE_TYPE_LENGTH);
        }
        if (bytes(machine_name).length > MAX_MACHINE_NAME_LENGTH) {
            revert StringTooLong("machine_name", MAX_MACHINE_NAME_LENGTH);
        }
        if (bytes(api_key_id).length > MAX_API_KEY_ID_LENGTH) {
            revert StringTooLong("api_key_id", MAX_API_KEY_ID_LENGTH);
        }
    }

    /// @notice Validate string lengths for updateMachineData (excludes machine_name)
    /// @param machine_type The machine type string
    /// @param api_key_id The API key ID string
    function _validateUpdateStringLengths(
        string memory machine_type,
        string memory api_key_id
    ) private pure {
        if (bytes(machine_type).length > MAX_MACHINE_TYPE_LENGTH) {
            revert StringTooLong("machine_type", MAX_MACHINE_TYPE_LENGTH);
        }
        if (bytes(api_key_id).length > MAX_API_KEY_ID_LENGTH) {
            revert StringTooLong("api_key_id", MAX_API_KEY_ID_LENGTH);
        }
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
    /// @param machine_type The type of the machine
    /// @param machine_name The name of the machine
    /// @param api_key_id The API key ID associated with the machine
    /// @return The token ID of the minted token
    function mint(address to, string memory machine_type, string memory machine_name, string memory api_key_id) external onlyOwner returns (uint256) {
        _validateStringLengths(machine_type, machine_name, api_key_id);

        uint256 tokenId = _nextTokenId;

        if (apiKeyToTokenId[api_key_id] != 0) {
            revert ApiKeyIdAlreadyUsed(api_key_id);
        }

        _nextTokenId++;
        _safeMint(to, tokenId);
        _setTokenURI(tokenId, Strings.toString(tokenId));

        machineData[tokenId] = MachineData({
            machineType: machine_type,
            machineName: machine_name,
            apiKeyId: api_key_id,
            createdAt: block.timestamp
        });

        apiKeyToTokenId[api_key_id] = tokenId;

        emit TokenMinted(to, tokenId, Strings.toString(tokenId), machine_type, machine_name, api_key_id);
        return tokenId;
    }

    /// @notice Batch mint tokens
    /// @param to The addresses to mint tokens to
    /// @param machine_type Array of machine types
    /// @param api_key_id Array of API key IDs
    function batchMint(address[] calldata to, string[] calldata machine_type, string[] memory machine_name, string[] calldata api_key_id) external onlyOwner {
        require(to.length == machine_type.length && to.length == api_key_id.length && machine_name.length == api_key_id.length, "Input array lengths must match");

        uint256 startId = _nextTokenId;

        for (uint256 i = 0; i < to.length; i++) {
            _validateStringLengths(machine_type[i], machine_name[i], api_key_id[i]);
            
            uint256 tokenId = startId + i;

            if (apiKeyToTokenId[api_key_id[i]] != 0) {
                revert ApiKeyIdAlreadyUsed(api_key_id[i]);
            }

            _safeMint(to[i], tokenId);
            _setTokenURI(tokenId, Strings.toString(tokenId));

            machineData[tokenId] = MachineData({
                machineType: machine_type[i],
                machineName: machine_name[i],
                apiKeyId: api_key_id[i],
                createdAt: block.timestamp
            });

            apiKeyToTokenId[api_key_id[i]] = tokenId;

            emit TokenMinted(to[i], tokenId, Strings.toString(tokenId), machine_type[i], machine_name[i], api_key_id[i]);
        }

        _nextTokenId = startId + to.length;
    }

    /// @notice Update machine data for a token
    /// @param tokenId The token ID to update
    /// @param machine_type The new machine type
    /// @param api_key_id The new API key ID
    function updateMachineData(
        uint256 tokenId,
        string memory machine_type,
        string memory api_key_id
    ) external onlyOwner {
        if (_ownerOf(tokenId) == address(0)) revert TokenDoesNotExist(tokenId);

        _validateUpdateStringLengths(machine_type, api_key_id);

        string memory currentApiKeyId = machineData[tokenId].apiKeyId;
        if (keccak256(bytes(currentApiKeyId)) != keccak256(bytes(api_key_id))) {
            if (apiKeyToTokenId[api_key_id] != 0) {
                revert ApiKeyIdAlreadyUsed(api_key_id);
            }
            delete apiKeyToTokenId[currentApiKeyId];
            apiKeyToTokenId[api_key_id] = tokenId;
        }

        machineData[tokenId].machineType = machine_type;
        machineData[tokenId].apiKeyId = api_key_id;

        emit TokenDataUpdated(tokenId, keccak256("machineData"), abi.encode(machine_type, api_key_id));
    }

    /// @notice Set additional metadata for a token
    /// @param tokenId The token ID
    /// @param key The metadata key
    /// @param value The metadata value
    function setTokenMetadata(
        uint256 tokenId,
        string memory key,
        string memory value
    ) external onlyOwner {
        if (_ownerOf(tokenId) == address(0)) revert TokenDoesNotExist(tokenId);

        tokenMetadata[tokenId][key] = value;
        emit TokenMetadataUpdated(tokenId, key, value);
    }

    /// @notice Get additional metadata for a token
    /// @param tokenId The token ID
    /// @param key The metadata key
    /// @return The metadata value
    function getTokenMetadata(uint256 tokenId, string memory key) external view returns (string memory) {
        return tokenMetadata[tokenId][key];
    }

    /// @notice Get machine data for a token
    /// @param tokenId The token ID
    /// @return The machine data struct
    function getMachineData(uint256 tokenId) external view returns (MachineData memory) {
        return machineData[tokenId];
    }

    /// @notice Check if an apiKeyId is already used and get its token ID
    /// @param apiKeyId The API key ID to check
    /// @return tokenId The token ID associated with the apiKeyId (0 if not used)
    function getTokenIdByApiKey(string memory apiKeyId) external view returns (uint256) {
        return apiKeyToTokenId[apiKeyId];
    }

    /// @notice Check if an apiKeyId is already used
    /// @param apiKeyId The API key ID to check
    /// @return Whether the apiKeyId is already used
    function isApiKeyIdUsed(string memory apiKeyId) external view returns (bool) {
        return apiKeyToTokenId[apiKeyId] != 0;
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
        // Clean up the apiKeyId mapping before burning
        string memory apiKeyId = machineData[tokenId].apiKeyId;
        delete apiKeyToTokenId[apiKeyId];
        delete machineData[tokenId];

        _burn(tokenId);
    }

    /// @notice Get the contract version
    /// @return The version string
    function version() external pure returns (string memory) {
        return "v1.3.0";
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
