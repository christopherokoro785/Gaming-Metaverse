# Gaming Asset Marketplace Smart Contract

## Overview

A decentralized platform built on Clarity for minting, trading, and managing in-game digital assets. This smart contract enables game developers and players to create verifiable digital ownership, trade assets in a peer-to-peer marketplace, rent assets temporarily, and earn rewards through an achievement system.

## Features

### Core Functionality

- **Asset Minting**: Create unique digital gaming assets with customizable metadata and transferability settings
- **Ownership Management**: Track and verify asset ownership on-chain with immutable records
- **Marketplace Trading**: List assets for sale and execute peer-to-peer transactions
- **Asset Rental System**: Temporary asset usage rights with configurable duration and pricing
- **Player Progression**: Track player experience points and levels
- **Achievement System**: Define achievements with requirements and reward players who meet criteria

## Contract Architecture

### Data Structures

**Digital Assets**
- Unique asset identifiers
- Owner principal addresses
- Metadata URI (max 256 characters)
- Transferability flag

**Marketplace Listings**
- Asset identifier
- Seller principal
- Asking price in microSTX
- Listing block height

**Player Progression**
- Total experience points (max 10,000)
- Current level (max 100)

**Rental Agreements**
- Asset owner and current renter
- Price per block
- Rental period (start and end blocks)
- Total payment amount

**Achievements**
- Achievement name and identifier
- Level and experience requirements
- Reward amount
- Active status
- Player claim tracking

## Public Functions

### Asset Management

**mint-single-asset**
```clarity
(mint-single-asset (metadata-location (string-utf8 256)) (can-be-transferred bool))
```
Mints a new gaming asset. Only callable by contract administrator.

**transfer-single-asset**
```clarity
(transfer-single-asset (asset-identifier uint) (recipient-address principal))
```
Transfers asset ownership to another player. Asset must be transferable.

**create-multiple-assets**
```clarity
(create-multiple-assets (metadata-locations (list 10 (string-utf8 256))) (transferability-flags (list 10 bool)))
```
Batch mints up to 10 assets in a single transaction. Administrator only.

**transfer-multiple-assets**
```clarity
(transfer-multiple-assets (asset-identifiers (list 10 uint)) (recipient-addresses (list 10 principal)))
```
Batch transfers up to 10 assets to different recipients.

### Marketplace Functions

**create-marketplace-listing**
```clarity
(create-marketplace-listing (asset-identifier uint) (sale-price uint))
```
Lists an asset for sale at specified price. Must own the asset.

**execute-asset-purchase**
```clarity
(execute-asset-purchase (asset-identifier uint))
```
Purchases a listed asset. Transfers STX to seller and asset to buyer.

**remove-marketplace-listing**
```clarity
(remove-marketplace-listing (asset-identifier uint))
```
Removes an active listing. Only callable by listing owner.

### Rental System

**create-asset-rental**
```clarity
(create-asset-rental (asset-identifier uint) (rental-price-per-block uint) (rental-duration-blocks uint))
```
Creates rental agreement for an asset. Sets price per block.

**rent-asset**
```clarity
(rent-asset (asset-identifier uint) (rental-duration-blocks uint))
```
Rents an asset for specified duration. Pays total cost upfront.

**terminate-asset-rental**
```clarity
(terminate-asset-rental (asset-identifier uint))
```
Ends active rental early. Callable by owner or renter.

### Player Progression

**update-player-progression**
```clarity
(update-player-progression (experience-points uint) (player-level uint))
```
Updates player's experience and level. Self-managed by players.

### Achievement System

**create-achievement**
```clarity
(create-achievement (achievement-name (string-utf8 256)) (required-level uint) (required-experience uint) (reward-amount uint))
```
Creates new achievement with requirements and rewards. Administrator only.

**claim-achievement-reward**
```clarity
(claim-achievement-reward (achievement-identifier uint))
```
Claims achievement reward if player meets requirements. One-time claim per achievement.

**deactivate-achievement**
```clarity
(deactivate-achievement (achievement-identifier uint))
```
Deactivates achievement to prevent future claims. Administrator only.

## Read-Only Functions

**get-asset-information**
```clarity
(get-asset-information (asset-identifier uint))
```
Returns complete asset details including owner and metadata.

**get-listing-information**
```clarity
(get-listing-information (asset-identifier uint))
```
Returns marketplace listing details if asset is listed.

**get-player-statistics**
```clarity
(get-player-statistics (player-address principal))
```
Returns player's experience and level data.

**get-rental-information**
```clarity
(get-rental-information (asset-identifier uint))
```
Returns rental agreement details for an asset.

**get-achievement-information**
```clarity
(get-achievement-information (achievement-identifier uint))
```
Returns achievement requirements and reward details.

**get-achievement-claim-status**
```clarity
(get-achievement-claim-status (player-address principal) (achievement-identifier uint))
```
Checks if player has claimed specific achievement.

**get-total-minted-assets**
```clarity
(get-total-minted-assets)
```
Returns total number of minted assets.

**get-total-achievements**
```clarity
(get-total-achievements)
```
Returns total number of created achievements.

## Configuration Constants

- Maximum Player Level: 100
- Maximum Experience Points: 10,000
- Metadata URI Character Limit: 256
- Batch Operation Limit: 10 assets per transaction
- Minimum Rental Duration: 144 blocks (approximately 1 day)
- Maximum Rental Duration: 52,560 blocks (approximately 1 year)

## Error Codes

- `ERR-UNAUTHORIZED-ACCESS (u100)`: Caller lacks required permissions
- `ERR-ASSET-NOT-FOUND (u101)`: Asset does not exist
- `ERR-FORBIDDEN-ACTION (u102)`: Action not allowed for this asset/user
- `ERR-INVALID-PARAMETERS (u103)`: Invalid function parameters
- `ERR-INVALID-PRICE-AMOUNT (u104)`: Price must be greater than zero
- `ERR-ASSET-ALREADY-RENTED (u105)`: Asset has active rental
- `ERR-RENTAL-NOT-FOUND (u106)`: No rental agreement exists
- `ERR-RENTAL-PERIOD-ACTIVE (u107)`: Rental period still active
- `ERR-ACHIEVEMENT-NOT-FOUND (u108)`: Achievement does not exist
- `ERR-ACHIEVEMENT-ALREADY-CLAIMED (u109)`: Player already claimed this achievement

## Usage Examples

### Minting an Asset
```clarity
(contract-call? .gaming-marketplace mint-single-asset "ipfs://QmExample123" true)
```

### Listing for Sale
```clarity
(contract-call? .gaming-marketplace create-marketplace-listing u1 u1000000)
```

### Purchasing an Asset
```clarity
(contract-call? .gaming-marketplace execute-asset-purchase u1)
```

### Creating a Rental
```clarity
(contract-call? .gaming-marketplace create-asset-rental u1 u100 u1000)
```

### Renting an Asset
```clarity
(contract-call? .gaming-marketplace rent-asset u1 u1000)
```

### Updating Progression
```clarity
(contract-call? .gaming-marketplace update-player-progression u5000 u25)
```

### Creating Achievement
```clarity
(contract-call? .gaming-marketplace create-achievement "Master Trader" u50 u5000 u100000)
```

### Claiming Achievement
```clarity
(contract-call? .gaming-marketplace claim-achievement-reward u1)
```

## Security Considerations

- Only contract administrator can mint assets and manage achievements
- Assets can only be transferred by their current owner
- Non-transferable assets cannot be sold or rented
- Rental payments are atomic with agreement creation
- Achievement rewards are paid from contract balance
- Players cannot claim achievements multiple times