# ArtisanDAO

A decentralized autonomous organization for creative practitioners built on the Stacks blockchain. ArtisanDAO enables artistic capability selection and showcase opportunity allocation through reputation-weighted voting mechanics.

## Overview

ArtisanDAO is a community governance platform designed for artists and creative practitioners. It provides a transparent, blockchain-based system for managing showcase opportunities, building reputation, and allocating resources through democratic voting weighted by community contribution and reputation.

## Features

### Core Functionality

- **Practitioner Registration**: Artists can register with their primary skills and portfolio
- **Reputation System**: Merit-based reputation scoring that increases with contributions
- **Showcase Proposals**: Community members can propose artistic showcase opportunities
- **Reputation-Weighted Voting**: Democratic decision-making where voting power is proportional to reputation
- **Capability Management**: Track and verify artisan skills and specializations
- **Proposal Finalization**: Select artists for opportunities based on community voting

### Key Characteristics

- Transparent governance through on-chain voting
- Reputation-based access control for proposal creation
- Portfolio verification system
- Immutable voting records
- Automated reputation awards for selected artisans

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks blockchain
- **Smart Contract Language**: Clarity 3.0
- **Contract Version**: 1.0.0

### Data Structures

#### Practitioners
Stores registered community members with:
- Reputation score (initial: 5)
- Total contributions count
- Registration block height
- Active status

#### Showcase Proposals
Manages opportunity proposals with:
- Proposer information
- Title and description (up to 100 and 500 characters)
- Opportunity type classification
- Vote tallies (total, for, against)
- Voting period (start/end blocks)
- Status tracking
- Selected artisan assignment

#### Votes
Records individual votes with:
- Vote weight (based on reputation)
- Vote direction (for/against)
- Block height timestamp

#### Artisan Capabilities
Tracks skills and verification:
- Primary skill (required)
- Up to 5 secondary skills
- Portfolio URI (up to 200 characters)
- Verification status

### Constants

- **Minimum Reputation to Propose**: 10
- **Initial Registration Reputation**: 5
- **Reputation Award for Selection**: 10

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Resource not found |
| u102 | err-already-exists | Resource already exists |
| u103 | err-unauthorized | Unauthorized action |
| u104 | err-invalid-amount | Invalid amount provided |
| u105 | err-already-voted | User has already voted |
| u106 | err-proposal-ended | Proposal voting period has ended |
| u107 | err-proposal-active | Proposal is still active |
| u108 | err-insufficient-reputation | Insufficient reputation to perform action |
| u109 | err-invalid-status | Invalid proposal status |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime and development tool
- [Node.js](https://nodejs.org/) v16+ (for testing)
- [Stacks Wallet](https://www.hiro.so/wallet) (for deployment and interaction)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ArtisanDAO
```

2. Navigate to the contract directory:
```bash
cd ArtisanDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

## Usage Examples

### Register as a Practitioner

```clarity
(contract-call? .ArtisanDAO register-practitioner
  "Digital Art"
  "https://portfolio.example.com/artist123")
```

### Update Your Capabilities

```clarity
(contract-call? .ArtisanDAO update-capabilities
  "Sculpture"
  (list "Digital Art" "3D Modeling" "Installation")
  "https://updated-portfolio.example.com")
```

### Create a Showcase Proposal

Requires minimum 10 reputation points.

```clarity
(contract-call? .ArtisanDAO create-showcase-proposal
  "Gallery Exhibition Spring 2026"
  "Seeking emerging artists for contemporary art showcase at Metro Gallery"
  "Exhibition"
  u1440) ;; Duration in blocks (approximately 10 days)
```

### Vote on a Proposal

```clarity
;; Vote in favor
(contract-call? .ArtisanDAO vote-on-proposal u0 true)

;; Vote against
(contract-call? .ArtisanDAO vote-on-proposal u0 false)
```

### Finalize a Proposal

After voting period ends, proposer or contract owner can finalize:

```clarity
(contract-call? .ArtisanDAO finalize-proposal
  u0
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Contract Functions Documentation

### Public Functions

#### register-practitioner
```clarity
(define-public (register-practitioner
  (primary-skill (string-ascii 50))
  (portfolio-uri (string-ascii 200))))
```
Registers a new practitioner in the DAO with initial reputation of 5.

**Parameters:**
- `primary-skill`: Main artistic discipline
- `portfolio-uri`: Link to portfolio or website

**Returns:** `(ok true)` on success

---

#### update-capabilities
```clarity
(define-public (update-capabilities
  (primary-skill (string-ascii 50))
  (secondary-skills (list 5 (string-ascii 50)))
  (portfolio-uri (string-ascii 200))))
```
Updates an existing practitioner's skills and portfolio.

**Requirements:** Must be registered practitioner

---

#### create-showcase-proposal
```clarity
(define-public (create-showcase-proposal
  (title (string-ascii 100))
  (description (string-ascii 500))
  (opportunity-type (string-ascii 50))
  (duration-blocks uint)))
```
Creates a new showcase opportunity proposal.

**Requirements:**
- Minimum 10 reputation points
- Active practitioner status
- Duration must be greater than 0

**Returns:** Proposal ID

---

#### vote-on-proposal
```clarity
(define-public (vote-on-proposal
  (proposal-id uint)
  (vote-for bool)))
```
Cast a reputation-weighted vote on an active proposal.

**Requirements:**
- Proposal must be active
- Voting period must not have ended
- Voter must not have already voted
- Voter must be an active practitioner

**Vote Weight:** Equal to voter's current reputation

---

#### finalize-proposal
```clarity
(define-public (finalize-proposal
  (proposal-id uint)
  (selected-artisan principal)))
```
Finalizes a proposal and selects an artisan for the opportunity.

**Requirements:**
- Only proposer or contract owner can finalize
- Voting period must have ended
- Proposal must still be in "active" status
- Selected artisan must be a registered practitioner

**Effects:** Awards 10 reputation points to selected artisan

---

#### award-reputation
```clarity
(define-public (award-reputation
  (practitioner principal)
  (amount uint)))
```
Awards reputation points to a practitioner.

**Requirements:** Contract owner only

---

#### deduct-reputation
```clarity
(define-public (deduct-reputation
  (practitioner principal)
  (amount uint)))
```
Deducts reputation points (for governance violations).

**Requirements:** Contract owner only

**Note:** Reputation cannot go below 0

---

#### toggle-practitioner-status
```clarity
(define-public (toggle-practitioner-status
  (practitioner principal)))
```
Toggles a practitioner's active status.

**Requirements:** Contract owner only

---

#### verify-artisan
```clarity
(define-public (verify-artisan
  (artisan principal)))
```
Marks an artisan's capabilities as verified.

**Requirements:** Contract owner only

### Read-Only Functions

#### get-practitioner
```clarity
(define-read-only (get-practitioner (practitioner principal)))
```
Retrieves practitioner details including reputation and contribution count.

---

#### get-artisan-capabilities
```clarity
(define-read-only (get-artisan-capabilities (artisan principal)))
```
Retrieves artisan's skills, portfolio, and verification status.

---

#### get-proposal
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
Retrieves complete proposal details.

---

#### get-vote
```clarity
(define-read-only (get-vote (proposal-id uint) (voter principal)))
```
Retrieves a specific vote record.

---

#### get-proposal-count
```clarity
(define-read-only (get-proposal-count))
```
Returns total number of proposals created.

---

#### can-create-proposal
```clarity
(define-read-only (can-create-proposal (practitioner principal)))
```
Checks if a practitioner meets requirements to create proposals.

---

#### get-proposal-approval-rate
```clarity
(define-read-only (get-proposal-approval-rate (proposal-id uint)))
```
Calculates approval percentage (0-100) for a proposal.

---

#### get-voting-power
```clarity
(define-read-only (get-voting-power (practitioner principal)))
```
Returns a practitioner's current voting power (reputation score).

## Testing

### Run Tests

```bash
npm test
```

### Run Tests with Coverage

```bash
npm run test:report
```

### Watch Mode

```bash
npm run test:watch
```

## Deployment Guide

### Local Development (Clarinet Console)

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract in the REPL environment.

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply -p testnet
```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Update network configuration for mainnet

2. Test thoroughly on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deployments apply -p mainnet
```

4. Verify on mainnet explorer

## Security Considerations

### Access Control

- **Contract Owner Privileges**: Only the contract owner can award/deduct reputation, toggle practitioner status, and verify artisans
- **Reputation Gates**: Proposal creation requires minimum 10 reputation points
- **Active Status**: Only active practitioners can vote and create proposals

### Voting Security

- **One Vote Per Proposal**: Duplicate voting is prevented through vote tracking
- **Time-Based Validation**: Proposals have defined start and end blocks
- **Weight Verification**: Vote weights are locked at time of voting based on current reputation

### Best Practices

1. **Reputation Management**: Contract owner should establish clear criteria for reputation awards and deductions
2. **Verification Process**: Implement thorough verification procedures before marking capabilities as verified
3. **Proposal Duration**: Choose appropriate voting periods based on community size and engagement
4. **Portfolio URIs**: Ensure URIs point to immutable or version-controlled resources
5. **Finalization**: Verify proposal results and community consensus before finalization

### Known Limitations

- Maximum 5 secondary skills per artisan
- Title limited to 100 characters, description to 500 characters
- Portfolio URI limited to 200 characters
- Reputation cannot be transferred between practitioners
- Proposals cannot be cancelled once created

## Governance Model

### Reputation Mechanics

- **Initial Registration**: 5 reputation points
- **Showcase Selection**: +10 reputation points
- **Custom Awards**: Variable amounts (owner discretion)
- **Violations**: Deductions through governance (owner discretion)

### Proposal Lifecycle

1. **Creation**: Active practitioner with 10+ reputation creates proposal
2. **Voting Period**: Community members vote with reputation-weighted votes
3. **End Block**: Voting period expires at specified block height
4. **Finalization**: Proposer or owner selects artisan based on results
5. **Execution**: Selected artisan receives reputation award

### Community Participation

- Voting power scales with reputation (contribution-based)
- Transparent voting records on-chain
- Equal opportunity for all active practitioners to participate
- Merit-based progression through reputation system

## Contributing

Contributions to improve ArtisanDAO are welcome. Please ensure:

1. All code follows Clarity best practices
2. Tests are included for new functionality
3. Documentation is updated accordingly
4. Changes maintain backward compatibility when possible

## License

This project is open source. Please refer to the LICENSE file for details.

## Support

For questions, issues, or suggestions:
- Open an issue in the repository
- Review existing proposals and voting records on-chain
- Consult Stacks blockchain documentation for general Clarity questions

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language. Developed with Clarinet development tools and the Hiro Systems SDK.
