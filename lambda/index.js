const { createPublicClient, http } = require("viem");
const { toCoinbaseSmartAccount } = require("viem/account-abstraction");
const { baseSepolia, base } = require("viem/chains");
const { privateKeyToAccount } = require("viem/accounts");
const { createBundlerClient } = require("viem/account-abstraction");

const BASE_RPC_URL = process.env.BASE_RPC_URL;
const BASE_SEPOLIA_RPC_URL = process.env.BASE_SEPOLIA_RPC_URL;
const RPC_URL =
  process.env.STAGE === "prod" ? BASE_RPC_URL : BASE_SEPOLIA_RPC_URL;

const PRIVATE_KEY = process.env.PRIVATE_KEY;
const ALLOWED_ORIGINS = new Set(
  (process.env.ALLOWED_ORIGINS ?? "")
    .split(",")
    .map((origin) => origin.trim())
    .filter(Boolean)
);

const getRequestOrigin = (event) => {
  const origin = event?.headers?.origin ?? event?.headers?.Origin;
  return typeof origin === "string" ? origin : undefined;
};

const BASE_SEPOLIA_OMI_NFT_CONTRACT_ADDRESS =
  "0x7c0EE697fE0889f173F4c81382463982a82264A9";
const BASE_OMI_NFT_CONTRACT_ADDRESS =
  "0xd62a1751f859da851ee3b0874b764395602338c6";
const OMI_NFT_CONTRACT_ADDRESS =
  process.env.STAGE === "prod"
    ? BASE_OMI_NFT_CONTRACT_ADDRESS
    : BASE_SEPOLIA_OMI_NFT_CONTRACT_ADDRESS;

const BASE_SEPOLIA_OMMI_NFT_CONTRACT_ADDRESS =
  "0x62967f2dc453ddb56b7ec39f6e8e3acb3e12ef32";
const BASE_OMMI_NFT_CONTRACT_ADDRESS =
  "0x4d571a868d30b89efc92350a864de5247506da32";
const OMMI_NFT_CONTRACT_ADDRESS =
  process.env.STAGE === "prod"
    ? BASE_OMMI_NFT_CONTRACT_ADDRESS
    : BASE_SEPOLIA_OMMI_NFT_CONTRACT_ADDRESS;

const CHAIN = process.env.STAGE === "prod" ? base : baseSepolia;

const MINT_TYPE = process.env.MINT_TYPE;

const MAX_MACHINE_TYPE_LENGTH = 64;
const MAX_MACHINE_NAME_LENGTH = 64;
const MAX_API_KEY_ID_LENGTH = 128;

const createResponse = (
  statusCode,
  data,
  isError = false,
  requestOrigin
) => {
  const headers = {
    "Content-Type": "application/json",
    "Access-Control-Allow-Headers": "Content-Type",
    "Access-Control-Allow-Methods": "OPTIONS,POST,GET",
    Vary: "Origin",
  };

  if (requestOrigin && ALLOWED_ORIGINS.has(requestOrigin)) {
    headers["Access-Control-Allow-Origin"] = requestOrigin;
  }

  return {
    statusCode,
    headers,
    body: JSON.stringify(isError ? { error: data } : data),
  };
};

const validateStringLengths = (machineType, machineName, apiKeyId) => {
  if (machineType && machineType.length > MAX_MACHINE_TYPE_LENGTH) {
    throw new Error(`machine_type exceeds maximum length of ${MAX_MACHINE_TYPE_LENGTH} characters`);
  }
  if (machineName && machineName.length > MAX_MACHINE_NAME_LENGTH) {
    throw new Error(`machine_name exceeds maximum length of ${MAX_MACHINE_NAME_LENGTH} characters`);
  }
  if (apiKeyId && apiKeyId.length > MAX_API_KEY_ID_LENGTH) {
    throw new Error(`api_key_id exceeds maximum length of ${MAX_API_KEY_ID_LENGTH} characters`);
  }
};

const mintNFT = async (
  mintType,
  recipientAddress,
  machine_type = null,
  machine_name = null,
  api_key_id = null
) => {
  if (!RPC_URL) {
    throw new Error("RPC endpoint environment variable is not configured");
  }
  if (!PRIVATE_KEY) {
    throw new Error("PRIVATE_KEY environment variable is not configured");
  }

  const client = createPublicClient({
    chain: CHAIN,
    transport: http(RPC_URL),
  });

  const owner = privateKeyToAccount(PRIVATE_KEY);
  const account = await toCoinbaseSmartAccount({
    client,
    owners: [owner],
  });

  const omiAbi = [
    {
      type: "function",
      name: "mint",
      inputs: [{ name: "to", type: "address", internalType: "address" }],
      outputs: [{ name: "", type: "uint256", internalType: "uint256" }],
      stateMutability: "nonpayable",
    },
    {
      type: "error",
      name: "OwnableUnauthorizedAccount",
      inputs: [{ name: "account", type: "address", internalType: "address" }],
    },
    {
      type: "error",
      name: "AccessControlUnauthorizedAccount",
      inputs: [
        { name: "account", type: "address", internalType: "address" },
        { name: "neededRole", type: "bytes32", internalType: "bytes32" },
      ],
    },
  ];

  const ommiAbi = [
    {
      type: "function",
      name: "mint",
      inputs: [
        { name: "to", type: "address", internalType: "address" },
        { name: "machine_type", type: "string", internalType: "string" },
        { name: "machine_name", type: "string", internalType: "string" },
        { name: "api_key_id", type: "string", internalType: "string" },
      ],
      outputs: [{ name: "", type: "uint256", internalType: "uint256" }],
      stateMutability: "nonpayable",
    },
    {
      type: "error",
      name: "OwnableUnauthorizedAccount",
      inputs: [{ name: "account", type: "address", internalType: "address" }],
    },
    {
      type: "error",
      name: "AccessControlUnauthorizedAccount",
      inputs: [
        { name: "account", type: "address", internalType: "address" },
        { name: "neededRole", type: "bytes32", internalType: "bytes32" },
      ],
    },
    {
      type: "error",
      name: "AddressAlreadyHasNFT",
      inputs: [{ name: "account", type: "address", internalType: "address" }],
    },
    { type: "error", name: "MaxSupplyExceeded", inputs: [] },
    { type: "error", name: "NotInitializing", inputs: [] },
    {
      type: "error",
      name: "TokenDoesNotExist",
      inputs: [{ name: "tokenId", type: "uint256", internalType: "uint256" }],
    },
    { type: "error", name: "TransfersDisabled", inputs: [] },
    {
      type: "error",
      name: "ApiKeyIdAlreadyUsed",
      inputs: [{ name: "apiKeyId", type: "string", internalType: "string" }],
    },
    {
      type: "error",
      name: "StringTooLong",
      inputs: [
        { name: "fieldName", type: "string", internalType: "string" },
        { name: "maxLength", type: "uint256", internalType: "uint256" }
      ],
    },
  ];

  const isOMI = mintType === "OMI";
  const abi = isOMI ? omiAbi : ommiAbi;
  const contractAddress = isOMI
    ? OMI_NFT_CONTRACT_ADDRESS
    : OMMI_NFT_CONTRACT_ADDRESS;
  const args = isOMI
    ? [recipientAddress]
    : [recipientAddress, machine_type, machine_name, api_key_id];

  console.log(`Minting ${mintType} NFT to ${recipientAddress}`);

  const bundlerClient = createBundlerClient({
    account,
    client,
    transport: http(RPC_URL),
    chain: CHAIN,
  });

  const mintTo = {
    abi: abi,
    functionName: "mint",
    to: contractAddress,
    args: args,
  };
  const calls = [mintTo];

  account.userOperation = {
    estimateGas: async (userOperation) => {
      const estimate = await bundlerClient.estimateUserOperationGas(
        userOperation
      );
      estimate.preVerificationGas = estimate.preVerificationGas * 2n;
      return estimate;
    },
  };

  const userOpHash = await bundlerClient.sendUserOperation({
    account,
    calls,
    paymaster: true,
  });

  const receipt = await bundlerClient.waitForUserOperationReceipt({
    hash: userOpHash,
  });

  return {
    success: true,
    userOpHash: receipt.userOpHash,
    blockscoutUrl: `https://base-sepolia.blockscout.com/op/${receipt.userOpHash}`,
    basescanUrl: `https://sepolia.basescan.org/address/${recipientAddress}`,
    transactionHash: receipt.receipt.transactionHash,
  };
};

exports.handler = async (event, context) => {
  const requestOrigin = getRequestOrigin(event);
  console.log("Received mint request");
  try {
    const body =
      typeof event.body === "string" ? JSON.parse(event.body) : event.body;

    if (!MINT_TYPE) {
      return createResponse(
        500,
        "MINT_TYPE environment variable is not set",
        true,
        requestOrigin
      );
    }

    if (MINT_TYPE !== "OMI" && MINT_TYPE !== "OMMI") {
      return createResponse(
        500,
        "Invalid MINT_TYPE. Must be 'OMI' or 'OMMI'",
        true,
        requestOrigin
      );
    }

    let result;
    if (MINT_TYPE === "OMI") {
      const recipientAddress =
        body?.recipientAddress || body?.to || event.recipientAddress;

      if (!recipientAddress) {
        return createResponse(
          400,
          "Missing required parameter: recipientAddress",
          true,
          requestOrigin
        );
      }

      result = await mintNFT(MINT_TYPE, recipientAddress);
    }

    if (MINT_TYPE === "OMMI") {
      const recipientAddress =
        body?.recipientAddress || body?.to || event.recipientAddress;
      const machineType = body?.machineType || event.machineType;
      const machineName = body?.machineName || event.machineName;
      const apiKeyId = body?.apiKeyId || event.apiKeyId;

      if (!recipientAddress || !machineType || !machineName || !apiKeyId) {
        console.log(
          `Received incomplete parameters - recipientAddress: ${
            recipientAddress ? "[REDACTED]" : "MISSING"
          }, machineType: ${
            machineType ? machineType : "MISSING"
          }, machineName: ${machineName ? machineName : "MISSING"}, apiKeyId: ${
            apiKeyId ? "[REDACTED]" : "MISSING"
          }`
        );
        return createResponse(
          400,
          "Missing required parameters: recipientAddress, machineType, machineName, apiKeyId",
          true,
          requestOrigin
        );
      }

      try {
        validateStringLengths(machineType, machineName, apiKeyId);
      } catch (error) {
        console.log(`String length validation failed: ${error.message}`);
        return createResponse(400, error.message, true, requestOrigin);
      }

      result = await mintNFT(
        MINT_TYPE,
        recipientAddress,
        machineType,
        machineName,
        apiKeyId
      );
    }

    console.log("✅ Transaction successfully sponsored!");
    console.log(
      `⛽ View sponsored UserOperation on blockscout: ${result.blockscoutUrl}`
    );
    console.log(`🔍 View NFT mint on basescan: ${result.basescanUrl}`);

    return createResponse(
      200,
      {
        message: "NFT minted successfully",
        data: result,
      },
      false,
      requestOrigin
    );
  } catch (error) {
    console.error("Error minting NFT:", error);

    return createResponse(
      500,
      {
        error: "Failed to mint NFT",
        details: error.message,
      },
      true,
      requestOrigin
    );
  }
};
