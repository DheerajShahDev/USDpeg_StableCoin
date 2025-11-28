PegUSD-Stablecoin is a decentralized, over-collateralized stablecoin protocol built using Solidity and Foundry. It enables users to mint the PegUSD token by depositing approved collateral assets such as ETH or WBTC. The system maintains the stability of the PegUSD peg through strict collateral checks, Chainlink oracle integration, and automated liquidations.

🚀 Key Features
1. Over-Collateralized Minting

Users must deposit collateral (ETH, WBTC, etc.) to mint PegUSD. Collateral value is verified via oracles.

2. Chainlink Oracle Pricing

Reliable, decentralized price feeds ensure accurate collateral valuations.

3. Health Factor Protection

The protocol automatically calculates the user's Health Factor to ensure over-collateralization.

4. Liquidation Engine

Accounts with low health factors become eligible for liquidation, ensuring the system stays solvent.

5. Peg Stability Logic

PegUSD is designed to stay stable around $1 through collateral requirements and safety buffers.

6. Built with Foundry

The entire project uses Foundry, enabling fast testing, fuzzing, invariant checks, and easy deployments.



🛠️ Tech Stack

Solidity 0.8.x

Foundry (forge, cast, anvil)

Chainlink Price Feeds

OpenZeppelin Libraries

📜 License

This project is licensed under the MIT License.

📣 Notes

This is an educational, experimental stablecoin project inspired by MakerDAO and Cyfrin's DSCEngine. Not intended for production without audits.