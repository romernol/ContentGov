# ContentGov

ContentGov is a transparent voting system for community standards and content policy decisions built on the Stacks blockchain. It enables community members to propose, vote on, and execute content governance policies through a decentralized, tamper-proof mechanism.

## Features

- **Proposal Creation**: Community members can create governance proposals with titles, descriptions, and categories
- **Weighted Voting**: Voting power can be assigned to community members based on reputation, tokens, or other criteria
- **Time-Limited Voting**: Proposals have defined voting periods (default: approximately 1 week)
- **Vote Transparency**: All votes are recorded on-chain and publicly verifiable
- **Execution Mechanism**: Proposals that meet voting thresholds can be executed automatically
- **Category-Based Governance**: Different proposal categories can have custom voting requirements
- **Anti-Double Voting**: Built-in protection against duplicate votes from the same address
- **Proposal Management**: Proposers and contract owners can deactivate proposals when necessary

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 2.0
- **Epoch**: 2.5
- **Voting Duration**: 1,008 blocks (approximately 1 week at 10-minute blocks)
- **Minimum Votes Required**: 10 votes for proposal validity
- **Passing Threshold**: 60% of votes must be in favor
- **Contract Version**: 1.0.0

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm for testing
- Stacks CLI for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ContentGov
```

2. Navigate to the contract directory:
```bash
cd ContentGov_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
npm test
```

## Usage Examples

### Creating a Proposal

```clarity
;; Create a new content policy proposal
(contract-call? .ContentGov create-proposal
  "Remove spam content rule"
  "This proposal suggests implementing automated spam detection and removal for posts containing repetitive promotional content"
  "content-moderation"
)
```

### Voting on a Proposal

```clarity
;; Vote in favor of proposal #1
(contract-call? .ContentGov vote u1 true)

;; Vote against proposal #1
(contract-call? .ContentGov vote u1 false)
```

### Executing a Proposal

```clarity
;; Execute proposal #1 after voting period ends
(contract-call? .ContentGov execute-proposal u1)
```

### Setting Voting Power

```clarity
;; Set voting power for a community member (owner only)
(contract-call? .ContentGov set-voting-power 'SP1EXAMPLE... u50)
```

## Contract Functions Documentation

### Public Functions

#### `create-proposal`
Creates a new governance proposal.

**Parameters:**
- `title` (string-ascii 100): The proposal title
- `description` (string-ascii 500): Detailed proposal description
- `category` (string-ascii 50): Proposal category

**Returns:** `(response uint uint)` - The new proposal ID on success

**Requirements:**
- Caller must have voting power > 0

#### `vote`
Casts a vote on an active proposal.

**Parameters:**
- `proposal-id` (uint): The ID of the proposal to vote on
- `vote-for` (bool): true for yes, false for no

**Returns:** `(response bool uint)` - Success confirmation

**Requirements:**
- Proposal must be active and within voting period
- Caller must have voting power > 0
- Caller must not have already voted on this proposal

#### `execute-proposal`
Executes a proposal that has passed voting requirements.

**Parameters:**
- `proposal-id` (uint): The ID of the proposal to execute

**Returns:** `(response bool uint)` - Success confirmation

**Requirements:**
- Voting period must have ended
- Proposal must have minimum required votes
- Proposal must have reached passing threshold (60%)
- Proposal must not already be executed

#### `set-voting-power`
Sets voting power for a community member (contract owner only).

**Parameters:**
- `voter` (principal): The address to set voting power for
- `power` (uint): The voting power amount

**Returns:** `(response bool uint)` - Success confirmation

#### `deactivate-proposal`
Deactivates a proposal (proposer or owner only).

**Parameters:**
- `proposal-id` (uint): The ID of the proposal to deactivate

**Returns:** `(response bool uint)` - Success confirmation

#### `set-category-settings`
Configures category-specific voting requirements (owner only).

**Parameters:**
- `category` (string-ascii 50): The category name
- `min-power` (uint): Minimum voting power required
- `threshold` (optional uint): Custom passing threshold

**Returns:** `(response bool uint)` - Success confirmation

### Read-Only Functions

#### `get-proposal`
Retrieves proposal details by ID.

#### `get-vote`
Gets vote details for a specific voter and proposal.

#### `get-voting-power`
Returns the voting power of a community member.

#### `get-next-proposal-id`
Returns the next proposal ID that will be assigned.

#### `can-execute-proposal`
Checks if a proposal meets execution requirements.

#### `get-proposal-stats`
Returns comprehensive voting statistics for a proposal.

#### `get-category-settings`
Retrieves category-specific voting requirements.

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
(contract-call? .ContentGov set-voting-power tx-sender u100)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Security Notes

### Access Controls
- Only the contract owner can set voting power and category settings
- Only proposers and the contract owner can deactivate proposals
- Voting power requirements prevent unauthorized participation

### Voting Integrity
- Double voting protection prevents manipulation
- Time-locked voting periods ensure fair participation
- Transparent vote counting with on-chain verification

### Proposal Validation
- Minimum vote thresholds prevent low-participation decisions
- Passing thresholds ensure majority consensus
- Category-based requirements allow flexible governance

### Potential Considerations
- Voting power distribution should be carefully managed to prevent centralization
- Proposal categories should be clearly defined for consistent governance
- Regular auditing of voting power assignments is recommended
- Consider implementing reputation-based voting power mechanisms

## Error Codes

- `u100` - ERR-UNAUTHORIZED: Caller lacks required permissions
- `u101` - ERR-PROPOSAL-NOT-FOUND: Proposal ID does not exist
- `u102` - ERR-PROPOSAL-EXPIRED: Voting period has ended
- `u103` - ERR-PROPOSAL-NOT-ACTIVE: Proposal has been deactivated
- `u104` - ERR-ALREADY-VOTED: Voter has already cast a vote
- `u105` - ERR-INSUFFICIENT-VOTING-POWER: Voter lacks required voting power
- `u106` - ERR-PROPOSAL-ALREADY-EXECUTED: Proposal has already been executed
- `u107` - ERR-VOTING-PERIOD-NOT-ENDED: Voting is still active
- `u108` - ERR-PROPOSAL-FAILED: Proposal did not meet passing threshold

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## License

This project is open source. Please refer to the LICENSE file for details.