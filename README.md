# CreatorIndex

Digital artisan economy protocol issuing synthetic tokens pegged to creator platform growth, content monetization infrastructure, and independent producer revenue acceleration.

## Overview

CreatorIndex is a decentralized smart contract protocol built on the Stacks blockchain that enables creators to monetize their content, build subscriber bases, and issue synthetic tokens tied to their growth metrics. The protocol provides a complete infrastructure for the creator economy, including content sales, tiered subscriptions, and a dynamic growth index system.

## Features

### Creator Management
- **Creator Registration**: Creators can register profiles with custom names and track their platform metrics
- **Account Control**: Creators can deactivate and reactivate their accounts as needed
- **Growth Index**: Dynamic scoring system that calculates creator value based on content count, subscriber count, and total revenue

### Content Monetization
- **Content Publishing**: Creators can publish content with custom pricing
- **Content Purchases**: Users can purchase content directly, with automatic revenue distribution
- **Purchase Tracking**: Full history of content purchases per user

### Subscription System
- **Tiered Subscriptions**: Creators can define up to 3 subscription tiers with custom pricing and benefits
- **Block-based Duration**: Subscriptions are measured in Stacks blocks for precise timing
- **Subscription Renewal**: Users can extend their subscriptions without interruption
- **Active Status Checking**: Real-time verification of subscription validity

### Token Economics
- **Platform Token (creator-index-token)**: Fungible token that can be purchased with STX
- **Creator-Specific Synthetic Tokens**: Each creator has their own synthetic token supply
- **Automatic Token Rewards**: Supporters receive synthetic tokens based on their spending and creator growth index
- **Token Transfers**: Users can transfer creator-specific tokens between wallets

### Platform Economics
- **Platform Fee**: 2.5% fee on all transactions (250 basis points)
- **Treasury Management**: Accumulated fees stored in platform treasury
- **Admin Controls**: Contract owner can adjust token prices and withdraw treasury funds

## Technical Specifications

| Specification | Value |
|--------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Clarity Version | 3 |
| Platform Fee | 2.5% (250 bps) |
| Default Token Price | 1,000,000 microSTX (1 STX) |
| Max Subscription Tiers | 3 |
| Growth Multiplier | 100 |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_NOT_AUTHORIZED | Caller is not authorized for this action |
| u101 | ERR_CREATOR_EXISTS | Creator profile already exists |
| u102 | ERR_CREATOR_NOT_FOUND | Creator profile not found |
| u103 | ERR_INSUFFICIENT_BALANCE | Insufficient token balance |
| u104 | ERR_INVALID_AMOUNT | Invalid amount specified |
| u105 | ERR_CONTENT_NOT_FOUND | Content ID not found |
| u106 | ERR_ALREADY_SUBSCRIBED | Active subscription already exists |
| u107 | ERR_NOT_SUBSCRIBED | No active subscription found |
| u108 | ERR_INVALID_TIER | Invalid subscription tier (must be 1-3) |
| u109 | ERR_CREATOR_INACTIVE | Creator account is inactive |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (latest version)
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) (optional, for deployment)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/CreatorIndex.git
cd CreatorIndex
```

2. Navigate to the contract directory:
```bash
cd CreatorIndex_contract
```

3. Install dependencies and verify the setup:
```bash
clarinet check
```

4. Run the test suite:
```bash
clarinet test
```

## Usage Examples

### Creator Operations

#### Register as a Creator
```clarity
(contract-call? .CreatorIndex register-creator u"Alice's Art Studio")
```

#### Publish Content
```clarity
;; Publish content priced at 10 STX (10,000,000 microSTX)
(contract-call? .CreatorIndex publish-content u"My First NFT Collection" u10000000)
```

#### Setup Subscription Tier
```clarity
;; Create tier 1 subscription: 1000 microSTX per block with benefits hash
(contract-call? .CreatorIndex setup-subscription-tier
    u1
    u"Basic Tier"
    u1000
    0x0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef)
```

### User Operations

#### Purchase Content
```clarity
;; Purchase content with ID 1
(contract-call? .CreatorIndex purchase-content u1)
```

#### Subscribe to a Creator
```clarity
;; Subscribe to creator for 1000 blocks at tier 1
(contract-call? .CreatorIndex subscribe 'ST1CREATOR... u1 u1000)
```

#### Renew Subscription
```clarity
;; Extend subscription by 500 blocks
(contract-call? .CreatorIndex renew-subscription 'ST1CREATOR... u500)
```

#### Buy Platform Tokens
```clarity
;; Buy 100 creator-index-tokens
(contract-call? .CreatorIndex buy-creator-tokens u100)
```

#### Transfer Creator Tokens
```clarity
;; Transfer 50 creator-specific tokens to another user
(contract-call? .CreatorIndex transfer-creator-tokens 'ST1CREATOR... u50 'ST1RECIPIENT...)
```

### Read Operations

#### Get Creator Profile
```clarity
(contract-call? .CreatorIndex get-creator 'ST1CREATOR...)
```

#### Check Subscription Status
```clarity
(contract-call? .CreatorIndex is-subscription-active 'ST1SUBSCRIBER... 'ST1CREATOR...)
```

#### Get Platform Statistics
```clarity
(contract-call? .CreatorIndex get-platform-stats)
```

#### Check Content Purchase
```clarity
(contract-call? .CreatorIndex has-purchased-content 'ST1BUYER... u1)
```

## Contract Functions Documentation

### Public Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-creator` | `name: string-utf8(64)` | Register a new creator profile |
| `deactivate-creator` | none | Deactivate caller's creator account |
| `reactivate-creator` | none | Reactivate caller's creator account |
| `publish-content` | `title: string-utf8(128), price: uint` | Publish new monetizable content |
| `purchase-content` | `content-id: uint` | Purchase content by ID |
| `setup-subscription-tier` | `tier: uint, name: string-utf8(32), price-per-block: uint, benefits-hash: buff(32)` | Configure a subscription tier |
| `subscribe` | `creator: principal, tier: uint, duration-blocks: uint` | Subscribe to a creator |
| `renew-subscription` | `creator: principal, additional-blocks: uint` | Extend existing subscription |
| `buy-creator-tokens` | `amount: uint` | Purchase platform tokens with STX |
| `transfer-creator-tokens` | `creator: principal, amount: uint, recipient: principal` | Transfer creator-specific tokens |
| `set-token-price` | `new-price: uint` | Admin: Update platform token price |
| `withdraw-treasury` | `amount: uint, recipient: principal` | Admin: Withdraw platform fees |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-creator` | `creator: principal` | Creator profile data or none |
| `get-content` | `content-id: uint` | Content details or none |
| `get-subscription` | `subscriber: principal, creator: principal` | Subscription data or none |
| `is-subscription-active` | `subscriber: principal, creator: principal` | Boolean |
| `get-subscription-tier` | `creator: principal, tier: uint` | Tier configuration or none |
| `get-creator-token-balance` | `holder: principal, creator: principal` | Token balance (uint) |
| `get-creator-token-supply` | `creator: principal` | Total supply (uint) |
| `get-platform-stats` | none | Platform statistics tuple |
| `has-purchased-content` | `buyer: principal, content-id: uint` | Boolean |
| `get-growth-index` | `creator: principal` | Growth index or none |
| `get-balance` | `account: principal` | Platform token balance |
| `get-total-supply` | none | Total platform token supply |

## Deployment Guide

### Local Development (Devnet)

1. Start the local Clarinet console:
```bash
cd CreatorIndex_contract
clarinet console
```

2. Deploy and interact with the contract in the REPL environment.

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Apply the deployment:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet first

2. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Apply the deployment:
```bash
clarinet deployments apply --mainnet
```

## Data Structures

### Creator Profile
```clarity
{
    name: (string-utf8 64),
    registered-at: uint,
    total-revenue: uint,
    subscriber-count: uint,
    content-count: uint,
    growth-index: uint,
    is-active: bool
}
```

### Content
```clarity
{
    creator: principal,
    title: (string-utf8 128),
    price: uint,
    created-at: uint,
    purchase-count: uint,
    total-revenue: uint
}
```

### Subscription
```clarity
{
    tier: uint,
    started-at: uint,
    expires-at: uint,
    total-paid: uint
}
```

### Subscription Tier
```clarity
{
    name: (string-utf8 32),
    price-per-block: uint,
    benefits-hash: (buff 32)
}
```

## Security Notes

### Access Control
- Only the contract owner (deployer) can modify token prices and withdraw treasury funds
- Creators can only modify their own profiles and content
- Users can only transfer tokens they own

### Input Validation
- All monetary amounts must be greater than zero
- Subscription tiers are restricted to values 1-3
- Creator accounts must be active for content publishing and subscriptions

### Financial Safety
- Platform fees are automatically calculated and deducted
- STX transfers use the built-in `stx-transfer?` function with proper error handling
- Treasury withdrawals are bounded by available balance

### Considerations
- **Re-entrancy**: Clarity's design prevents re-entrancy attacks
- **Integer Overflow**: Clarity uses safe arithmetic operations
- **Front-running**: Users should be aware of potential front-running on public blockchains
- **Creator Inactivity**: Inactive creators cannot receive new subscriptions or content purchases, but existing subscriptions remain valid

### Audit Recommendations
- Conduct a professional security audit before mainnet deployment
- Test all edge cases with comprehensive unit tests
- Monitor contract activity after deployment
- Consider implementing a pause mechanism for emergency situations

## License

MIT License

## Contributing

Contributions are welcome. Please submit pull requests with comprehensive test coverage and documentation updates.
