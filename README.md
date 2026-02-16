# ArtistIndex

A decentralized reputation system for digital collectible artists on the Stacks blockchain. ArtistIndex tracks artist authenticity, royalty compliance, and collection performance through on-chain verification and metadata oracles.

## Overview

ArtistIndex provides a trustless infrastructure for managing artist reputations in the digital collectibles ecosystem. The contract enables artist registration, collection management, authenticity verification through oracles, and comprehensive royalty tracking to ensure compliance and transparency.

## Features

- **Artist Registry**: Decentralized registration system with verification status and reputation scoring
- **Collection Management**: Create and track digital collectible collections with customizable royalty settings
- **Oracle-Based Verification**: Third-party oracles verify collection quality and individual item authenticity
- **Royalty Tracking**: Automated tracking of royalty payments with compliance monitoring
- **Reputation System**: Dynamic reputation scoring based on sales performance and compliance history
- **Performance Metrics**: Time-based metrics tracking sales volume, royalty collection, and compliance violations
- **Authenticity Verification**: Individual item verification with metadata hash storage
- **Compliance Monitoring**: Track royalty payment compliance rates per artist and collection

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (version 3)
- **Contract Version**: 1.0.0
- **Epoch**: Latest

### Key Parameters

- **Reputation Score**: 0-10000 scale (representing 0.00-100.00%)
- **Platform Fee**: 2.5% (250 basis points)
- **Royalty Range**: 0-50% (0-5000 basis points)
- **Metrics Period**: ~30 days (4320 blocks)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (for development tools)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ArtistIndex
```

2. Navigate to the contract directory:
```bash
cd ArtistIndex_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
clarinet test
```

5. Check the contract:
```bash
clarinet check
```

## Usage Examples

### Register as an Artist

```clarity
(contract-call? .ArtistIndex register-artist "Artist Name")
```

Returns the newly assigned artist ID upon successful registration.

### Create a Collection

```clarity
(contract-call? .ArtistIndex create-collection
    "Collection Name"
    u"Collection description here"
    u1000  ;; total items
    u500)  ;; 5% royalty (500 basis points)
```

### Verify Collection Quality (Oracle Only)

```clarity
(contract-call? .ArtistIndex verify-collection-quality
    u1      ;; collection-id
    u8500)  ;; quality score (85.00%)
```

### Record Royalty Payment

```clarity
(contract-call? .ArtistIndex record-royalty-payment
    u1                              ;; collection-id
    u1                              ;; payment-id
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; artist principal
    u1000000                        ;; amount in microSTX
    true)                           ;; compliant
```

### Query Artist Information

```clarity
;; By artist ID
(contract-call? .ArtistIndex get-artist u1)

;; By wallet address
(contract-call? .ArtistIndex get-artist-by-wallet 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Query Collection Information

```clarity
(contract-call? .ArtistIndex get-collection u1)
```

### Get Artist Metrics

```clarity
;; Current period metrics
(contract-call? .ArtistIndex get-current-artist-metrics u1)

;; Specific period metrics
(contract-call? .ArtistIndex get-artist-metrics u1 u5)
```

## Contract Functions Documentation

### Public Functions

#### Artist Management

**`register-artist`**
- Parameters: `name (string-ascii 100)`
- Description: Registers a new artist with the given name
- Returns: Artist ID
- Initial reputation: 50.00 (5000/10000)
- Restrictions: One registration per wallet

**`verify-artist`**
- Parameters: `artist-id (uint)`
- Description: Verifies an artist profile (owner only)
- Returns: Boolean success
- Access: Contract owner only

**`update-reputation`**
- Parameters: `artist-id (uint)`, `new-score (uint)`
- Description: Updates artist reputation score
- Returns: Boolean success
- Access: Contract owner or registered oracles
- Score range: 0-10000

#### Collection Management

**`create-collection`**
- Parameters: `name (string-ascii 100)`, `description (string-utf8 500)`, `total-items (uint)`, `royalty-percentage (uint)`
- Description: Creates a new collection under the caller's artist profile
- Returns: Collection ID
- Restrictions: Maximum royalty of 50% (5000 basis points)

**`update-floor-price`**
- Parameters: `collection-id (uint)`, `new-price (uint)`
- Description: Updates the floor price for a collection
- Returns: Boolean success
- Access: Collection owner only

#### Oracle Functions

**`register-oracle`**
- Parameters: `oracle (principal)`
- Description: Registers a new verification oracle
- Returns: Boolean success
- Access: Contract owner only

**`verify-collection-quality`**
- Parameters: `collection-id (uint)`, `quality-score (uint)`
- Description: Oracle verification of collection quality
- Returns: Boolean success
- Access: Registered oracles only
- Score range: 0-10000

**`verify-item`**
- Parameters: `collection-id (uint)`, `item-id (uint)`, `metadata-hash (string-ascii 64)`, `authentic (bool)`
- Description: Verifies individual item authenticity
- Returns: Boolean success
- Access: Registered oracles only

#### Royalty Tracking

**`record-royalty-payment`**
- Parameters: `collection-id (uint)`, `payment-id (uint)`, `artist (principal)`, `amount (uint)`, `compliant (bool)`
- Description: Records a royalty payment transaction
- Returns: Boolean success
- Updates: Collection volume, artist metrics, compliance tracking

### Read-Only Functions

**`get-artist`** - Retrieve artist data by ID

**`get-artist-by-wallet`** - Retrieve artist data by wallet address

**`get-collection`** - Retrieve collection data by ID

**`get-item-verification`** - Get verification status of specific item

**`get-artist-metrics`** - Get performance metrics for specific period

**`get-current-artist-metrics`** - Get current period metrics

**`get-royalty-payment`** - Get royalty payment details

**`is-oracle`** - Check if address is registered oracle

**`get-oracle-info`** - Get oracle statistics

**`get-compliance-rate`** - Get artist's royalty compliance rate

**`get-platform-fee`** - Get current platform fee percentage

**`get-next-artist-id`** - Get next available artist ID

**`get-next-collection-id`** - Get next available collection ID

## Deployment Guide

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply -p testnet
```

### Mainnet Deployment

1. Review and configure mainnet settings in `settings/Mainnet.toml`

2. Ensure thorough testing on testnet

3. Deploy to mainnet:
```bash
clarinet deployments apply -p mainnet
```

4. Verify contract deployment:
```bash
clarinet deployments check -p mainnet
```

### Post-Deployment

1. Register initial oracles using the contract owner account
2. Verify contract functionality with test transactions
3. Document deployed contract address
4. Set up monitoring for contract events

## Data Structures

### Artist Record
```clarity
{
    wallet: principal,
    name: (string-ascii 100),
    verified: bool,
    reputation-score: uint,
    total-collections: uint,
    total-sales: uint,
    royalty-compliance-rate: uint,
    created-at: uint,
    updated-at: uint
}
```

### Collection Record
```clarity
{
    artist-id: uint,
    name: (string-ascii 100),
    description: (string-utf8 500),
    total-items: uint,
    verified-items: uint,
    floor-price: uint,
    total-volume: uint,
    royalty-percentage: uint,
    authenticity-verified: bool,
    quality-score: uint,
    created-at: uint,
    updated-at: uint
}
```

### Artist Metrics
```clarity
{
    sales-count: uint,
    volume: uint,
    royalty-collected: uint,
    compliance-violations: uint
}
```

## Error Codes

- `u100` - `err-owner-only`: Function requires contract owner
- `u101` - `err-not-found`: Requested resource not found
- `u102` - `err-already-exists`: Resource already exists
- `u103` - `err-unauthorized`: Caller not authorized
- `u104` - `err-invalid-parameters`: Invalid function parameters
- `u105` - `err-not-oracle`: Caller is not a registered oracle
- `u106` - `err-invalid-score`: Score outside valid range (0-10000)

## Security Considerations

### Access Control
- Contract owner has exclusive rights to verify artists and register oracles
- Artists can only modify their own collections
- Oracles must be registered and active to perform verifications

### Data Integrity
- Wallet-to-artist mapping prevents duplicate registrations
- Reputation scores bounded to 0-10000 range
- Royalty percentages capped at 50% (5000 basis points)
- Metadata hashes stored for authenticity verification

### Best Practices
- Always verify artist registration before collection creation
- Validate oracle status before accepting verification data
- Monitor compliance rates to identify pattern anomalies
- Regular audits of royalty payment records
- Use multiple oracles for critical verification decisions

### Known Limitations
- Period-based metrics cannot be retroactively modified
- Artist wallet addresses cannot be changed after registration
- Payment IDs must be managed externally to prevent conflicts
- Oracle reputation system requires manual oversight

## Contributing

Contributions are welcome. Please ensure:
- All tests pass before submitting
- Code follows Clarity best practices
- Documentation is updated for new features
- Security considerations are addressed

## License

This project is provided as-is for digital collectible platforms and artist reputation management on the Stacks blockchain.

## Support

For issues, questions, or contributions, please refer to the project repository or contact the development team.
