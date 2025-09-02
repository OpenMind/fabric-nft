const { createPublicClient, http } = require("viem");
const { toCoinbaseSmartAccount } = require("viem/account-abstraction");
const { baseSepolia } = require("viem/chains");
const { privateKeyToAccount } = require("viem/accounts");
const { createBundlerClient } = require("viem/account-abstraction");

const BASE_RPC_URL = "https://api.developer.coinbase.com/rpc/v1/base/bYkOpHtyq9c96MD41iF39u9KWcJbDzxs"
const BASE_SEPOLIA_DEV_RPC_URL = "https://api.developer.coinbase.com/rpc/v1/base-sepolia/bYkOpHtyq9c96MD41iF39u9KWcJbDzxs"

const RPC_URL = process.env.STAGE === "prod" ? BASE_RPC_URL : BASE_SEPOLIA_DEV_RPC_URL;

const PRIVATE_KEY = process.env.PRIVATE_KEY;

const BASE_SEPOLIA_NFT_CONTRACT_ADDRESS = "0x7c0EE697fE0889f173F4c81382463982a82264A9";
const BASE_NFT_CONTRACT_ADDRESS = "0x1A92f7381B9F03921564a437210bB9396471050C";

const NFT_CONTRACT_ADDRESS = process.env.STAGE === "prod" ? BASE_NFT_CONTRACT_ADDRESS : BASE_SEPOLIA_NFT_CONTRACT_ADDRESS;

const mintNFT = async (recipientAddress, tokenUri) => {

  const client = createPublicClient({
    chain: baseSepolia,
    transport: http(RPC_URL),
  });

  const owner = privateKeyToAccount(PRIVATE_KEY);
  const account = await toCoinbaseSmartAccount({
    client,
    owners: [owner],
  });

  const abi = [
    {
      type: "function",
      name: "mint",
      inputs: [
        { name: "to", type: "address", internalType: "address" },
        { name: "uri", type: "string", internalType: "string" },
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
  ];

  console.log(`Minting NFT to ${recipientAddress}`);

  const bundlerClient = createBundlerClient({
    account,
    client,
    transport: http(RPC_URL),
    chain: baseSepolia,
  });

  const mintTo = {
    abi: abi,
    functionName: "mint",
    to: NFT_CONTRACT_ADDRESS,
    args: [recipientAddress, tokenUri],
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
  console.log("Received event:", JSON.stringify(event, null, 2));
  try {
    const body =
      typeof event.body === "string" ? JSON.parse(event.body) : event.body;

    const recipientAddress =
      body?.recipientAddress || body?.to || event.recipientAddress;
    const tokenUri = body?.tokenUri || body?.uri || event.tokenUri || "1";

    if (!recipientAddress) {
      return {
        statusCode: 400,
        headers: {
          "Content-Type": "application/json",
          "Access-Control-Allow-Origin": "*",
          "Access-Control-Allow-Headers": "Content-Type",
          "Access-Control-Allow-Methods": "OPTIONS,POST,GET",
        },
        body: JSON.stringify({
          error: "Missing required parameter: recipientAddress",
        }),
      };
    }

    const result = await mintNFT(recipientAddress, tokenUri);

    console.log("✅ Transaction successfully sponsored!");
    console.log(
      `⛽ View sponsored UserOperation on blockscout: ${result.blockscoutUrl}`
    );
    console.log(`🔍 View NFT mint on basescan: ${result.basescanUrl}`);

    return {
      statusCode: 200,
      headers: {
        "Content-Type": "application/json",
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Headers": "Content-Type",
        "Access-Control-Allow-Methods": "OPTIONS,POST,GET",
      },
      body: JSON.stringify({
        message: "NFT minted successfully",
        data: result,
      }),
    };
  } catch (error) {
    console.error("Error minting NFT:", error);

    return {
      statusCode: 500,
      headers: {
        "Content-Type": "application/json",
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Headers": "Content-Type",
        "Access-Control-Allow-Methods": "OPTIONS,POST,GET",
      },
      body: JSON.stringify({
        error: "Failed to mint NFT",
        details: error.message,
      }),
    };
  }
};
