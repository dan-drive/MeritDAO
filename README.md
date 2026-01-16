# MeritDAO

Excellence recognition protocol enabling peer-driven voting for professional achievements with tokenized recognition and reputation accumulation mechanics.

## Overview

MeritDAO is a decentralized protocol built on the Stacks blockchain that enables communities to recognize and reward professional excellence through a peer-driven nomination and voting system. The protocol introduces the MERIT token as a tangible representation of recognition, while maintaining an on-chain reputation system that influences voting power.

## Features

### Core Functionality
- **Peer Nominations**: Any community member can nominate others for professional achievements
- **Weighted Voting**: Votes carry different weights based on the voter's accumulated reputation
- **Time-Bounded Voting**: Each nomination has a 24-hour voting window (~144 blocks)
- **Threshold-Based Recognition**: Nominations require a minimum of 3 weighted votes to achieve recognition
- **MERIT Token Rewards**: Successful nominees receive tokenized recognition that can be transferred

### Reputation System
- **Reputation Accumulation**: Members earn reputation points through various activities
- **Vote Weight Scaling**: Higher reputation translates to greater voting influence
- **Activity Incentives**: Both nominators and voters receive reputation boosts for participation

### Token Economics
- **Recognition Rewards**: 100 base MERIT tokens for recognized achievements
- **Voter Rewards**: 10 MERIT tokens for participating in voting
- **Category Multipliers**: Different achievement categories can have varying reward multipliers
- **Transferable Tokens**: MERIT tokens can be freely transferred between accounts

## Technical Specifications

| Parameter | Value | Description |
|-----------|-------|-------------|
| Blockchain | Stacks | Bitcoin Layer 2 |
| Language | Clarity | Smart contract language |
| Token Standard | SIP-010 Compatible | Fungible token |
| Voting Period | 144 blocks | ~24 hours |
| Min Votes Threshold | 3 | Weighted votes required |
| Base Recognition Reward | 100 MERIT | For nominees |
| Voter Reward | 10 MERIT | Per participation |
| Reputation per Recognition | 50 points | For recognized nominees |

### Vote Weight Tiers

| Reputation | Vote Weight |
|------------|-------------|
| 0-49 | 1x |
| 50-199 | 2x |
| 200-499 | 3x |
| 500+ | 5x |

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (for testing)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/MeritDAO.git
cd MeritDAO
```

2. Install dependencies:
```bash
cd MeritDAO_contract
npm install
```

3. Verify the setup:
```bash
clarinet check
```

## Usage Examples

### Creating a Nomination

Nominate a peer for a professional achievement:

```clarity
(contract-call? .MeritDAO create-nomination
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; nominee address
    "technical-leadership"                        ;; category
    u"Exceptional contribution to system architecture and mentoring junior developers"
)
```

### Voting on a Nomination

Cast a weighted vote for an existing nomination:

```clarity
(contract-call? .MeritDAO vote-for-nomination u0)  ;; nomination-id
```

### Finalizing a Nomination

After the voting period ends, finalize the nomination to determine recognition:

```clarity
(contract-call? .MeritDAO finalize-nomination u0)  ;; nomination-id
```

### Claiming Rewards

**For recognized nominees:**
```clarity
(contract-call? .MeritDAO claim-recognition-reward u0)  ;; nomination-id
```

**For voters:**
```clarity
(contract-call? .MeritDAO claim-voter-reward u0)  ;; nomination-id
```

### Transferring MERIT Tokens

```clarity
(contract-call? .MeritDAO transfer-merit
    u50                                           ;; amount
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7   ;; recipient
)
```

## Contract Functions Documentation

### Public Functions

#### `create-nomination`
Creates a new nomination for professional excellence.

**Parameters:**
- `nominee` (principal): Address of the person being nominated
- `category` (string-ascii 50): Achievement category
- `description` (string-utf8 500): Detailed description of the achievement

**Returns:** `(response uint uint)` - Nomination ID on success

**Constraints:**
- Cannot nominate yourself (ERR-SELF-NOMINATION)
- Nominator receives 5 reputation points

---

#### `vote-for-nomination`
Cast a vote for an active nomination.

**Parameters:**
- `nomination-id` (uint): ID of the nomination to vote for

**Returns:** `(response uint uint)` - Vote weight applied

**Constraints:**
- Nomination must be active (ERR-VOTING-CLOSED)
- Cannot vote for your own nomination (ERR-SELF-VOTE)
- Cannot vote twice on the same nomination (ERR-ALREADY-VOTED)
- Voter receives 2 reputation points

---

#### `finalize-nomination`
Finalize a nomination after the voting period ends.

**Parameters:**
- `nomination-id` (uint): ID of the nomination to finalize

**Returns:** `(response bool uint)` - `true` if recognized, `false` if threshold not met

**Constraints:**
- Voting period must have ended
- Nomination must still be active
- If vote count >= threshold: nominee receives 50 reputation points

---

#### `claim-recognition-reward`
Claim MERIT tokens for a recognized achievement.

**Parameters:**
- `nomination-id` (uint): ID of the recognized nomination

**Returns:** `(response uint uint)` - Amount of MERIT tokens claimed

**Constraints:**
- Caller must be the nominee (ERR-NOT-AUTHORIZED)
- Nomination must be recognized
- Reward cannot be claimed twice (ERR-ALREADY-CLAIMED)

---

#### `claim-voter-reward`
Claim MERIT tokens for participating in voting.

**Parameters:**
- `nomination-id` (uint): ID of the finalized nomination

**Returns:** `(response uint uint)` - Amount of MERIT tokens claimed (10)

**Constraints:**
- Caller must have voted on this nomination
- Nomination must be finalized
- Reward cannot be claimed twice (ERR-ALREADY-CLAIMED)

---

#### `transfer-merit`
Transfer MERIT tokens to another account.

**Parameters:**
- `amount` (uint): Number of tokens to transfer
- `recipient` (principal): Destination address

**Returns:** `(response bool uint)` - Success status

---

#### `set-category-multiplier` (Owner Only)
Set the reward multiplier for an achievement category.

**Parameters:**
- `category` (string-ascii 50): Category name
- `multiplier` (uint): Multiplier value (100 = 1x, 150 = 1.5x)

**Returns:** `(response bool uint)` - Success status

**Constraints:**
- Only contract owner can call this function

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `get-nomination` | `nomination-id: uint` | `optional nomination` | Get full nomination details |
| `get-reputation` | `member: principal` | `uint` | Get member's reputation score |
| `has-voted` | `nomination-id: uint, voter: principal` | `bool` | Check if user voted on nomination |
| `get-vote` | `nomination-id: uint, voter: principal` | `optional vote` | Get vote details |
| `get-total-nominations` | none | `uint` | Total nominations created |
| `get-total-recognitions` | none | `uint` | Total recognitions awarded |
| `get-merit-balance` | `account: principal` | `uint` | MERIT token balance |
| `is-voting-open` | `nomination-id: uint` | `bool` | Check if voting is still active |
| `get-category-multiplier` | `category: string-ascii` | `uint` | Get category reward multiplier |
| `get-member-achievements` | `member: principal` | `list uint` | List of member's recognition IDs |
| `calculate-vote-weight` | `reputation: uint` | `uint` | Calculate vote weight for reputation |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks permission for this action |
| u101 | ERR-ALREADY-VOTED | User has already voted on this nomination |
| u102 | ERR-NOMINATION-NOT-FOUND | Nomination ID does not exist |
| u103 | ERR-VOTING-CLOSED | Voting period has ended or nomination is inactive |
| u104 | ERR-SELF-NOMINATION | Cannot nominate yourself |
| u105 | ERR-SELF-VOTE | Cannot vote for your own nomination |
| u106 | ERR-INSUFFICIENT-REPUTATION | Reputation requirement not met |
| u107 | ERR-NOMINATION-EXISTS | Duplicate nomination detected |
| u108 | ERR-INVALID-CATEGORY | Invalid achievement category |
| u109 | ERR-ALREADY-CLAIMED | Reward has already been claimed |

## Deployment Guide

### Local Development

1. Start a local Clarinet console:
```bash
cd MeritDAO_contract
clarinet console
```

2. Deploy and test contracts interactively in the REPL.

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Generate and review deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

## Testing

Run the test suite:

```bash
cd MeritDAO_contract
npm test
```

Run tests with coverage:

```bash
npm run test:coverage
```

## Security Notes

### Access Control
- Only the contract owner can modify category multipliers
- Users can only claim rewards for their own nominations/votes
- Self-nomination and self-voting are explicitly prevented

### Economic Safeguards
- Voting period limits prevent indefinite voting manipulation
- Minimum vote threshold ensures community consensus
- Reputation-weighted voting reduces Sybil attack effectiveness

### Best Practices
- Always verify nomination IDs before interacting
- Monitor voting periods to ensure timely finalization
- Review category multipliers before creating nominations
- Keep private keys secure; lost keys mean lost tokens

### Audit Status
This contract has not undergone a formal security audit. Use at your own risk in production environments.

### Known Limitations
- Member achievements are limited to 50 entries per address
- Category names are limited to 50 ASCII characters
- Descriptions are limited to 500 UTF-8 characters
- No mechanism to extend voting periods once created

## Project Structure

```
MeritDAO/
├── MeritDAO_contract/
│   ├── contracts/
│   │   └── MeritDAO.clar       # Main smart contract
│   ├── tests/                   # Test files
│   ├── settings/                # Network configurations
│   ├── Clarinet.toml           # Clarinet configuration
│   ├── package.json            # Node.js dependencies
│   └── vitest.config.js        # Test configuration
├── .gitignore
└── README.md
```

## License

This project is open source. Please review the LICENSE file for terms of use.

## Contributing

Contributions are welcome. Please submit issues and pull requests through the project repository.

## Support

For questions and support, please open an issue in the project repository.
