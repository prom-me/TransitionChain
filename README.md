# TransitionChain

A decentralized governance platform for renewable energy transition built on the Stacks blockchain. TransitionChain enables communities to propose, vote on, and fund clean power adoption initiatives and carbon reduction targets through a transparent, escrow-backed system.

## Overview

TransitionChain provides a democratic framework for managing the transition to renewable energy. Community members can register as voters, create proposals for clean energy projects with specific carbon reduction targets, fund these proposals through escrowed STX tokens, and collectively decide which initiatives receive implementation funding.

## Features

- **Community Governance**: Democratic voting system with registered voter participation
- **Escrow-Locked Funding**: Secure fund management with STX tokens locked until proposal execution
- **Carbon Reduction Tracking**: Each proposal includes measurable carbon reduction targets (0-100%)
- **Transparent Voting**: On-chain vote tracking with quorum and approval thresholds
- **Voter Registration**: One-person-one-vote system with voting power tracking
- **Proposal Lifecycle Management**: Complete workflow from creation through funding to execution
- **Time-Bound Voting**: Fixed voting periods to ensure timely decision-making
- **Read-Only Query Functions**: Comprehensive data access for transparency

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity Smart Contract
- **Version**: 1.0.0

### Governance Parameters
- **Voting Period**: 1440 blocks (~10 days, assuming 10-minute block times)
- **Quorum Requirement**: 20% of total registered voters
- **Approval Threshold**: 51% of votes cast must be "yes"
- **Voting Power**: 1 vote per registered voter

### Contract Architecture

**Data Structures:**
- `Proposals`: Stores proposal metadata, voting results, and execution status
- `Votes`: Records individual votes per proposal
- `RegisteredVoters`: Maintains voter registry with voting power
- `ProposalFunds`: Tracks escrow balances for each proposal

**Error Codes:**
- `u100`: Not authorized
- `u101`: Proposal not found
- `u102`: Already voted
- `u103`: Proposal voting period ended
- `u104`: Proposal did not pass
- `u105`: Insufficient funds
- `u106`: Funds already released
- `u107`: Proposal still active
- `u108`: Invalid parameters

## Installation

### Prerequisites

1. **Clarinet**: Stacks smart contract development tool
   ```bash
   curl --proto '=https' --tlsv1.2 -sSf https://clarinet.sh | sh
   ```

2. **Node.js**: Required for testing framework
   ```bash
   # Install Node.js (v16 or higher recommended)
   # Visit https://nodejs.org/
   ```

### Setup

1. Clone the repository:
   ```bash
   git clone <repository-url>
   cd TransitionChain
   ```

2. Navigate to the contract directory:
   ```bash
   cd TransitionChain_contract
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
   clarinet test
   ```

## Usage Examples

### 1. Register as a Voter

Before participating in governance, users must register:

```clarity
(contract-call? .TransitionChain register-voter)
```

**Returns**: `(ok true)` on success

### 2. Create a Proposal

Submit a new renewable energy transition proposal:

```clarity
(contract-call? .TransitionChain create-proposal
  "Solar Panel Installation"
  "Install 500kW solar panels on municipal buildings to reduce grid dependence and carbon emissions"
  u30  ;; 30% carbon reduction target
  u1000000000  ;; 1000 STX funding request (in microSTX)
)
```

**Returns**: `(ok proposal-id)`

**Parameters**:
- `title`: Max 100 ASCII characters
- `description`: Max 500 ASCII characters
- `carbon-reduction-target`: Integer 1-100 (percentage)
- `funding-amount`: Amount in microSTX (1 STX = 1,000,000 microSTX)

### 3. Fund a Proposal

Lock STX tokens in escrow to support a proposal:

```clarity
(contract-call? .TransitionChain fund-proposal
  u1  ;; proposal-id
  u500000000  ;; 500 STX
)
```

**Returns**: `(ok true)` after transferring STX to contract escrow

### 4. Vote on a Proposal

Cast your vote during the active voting period:

```clarity
;; Vote YES
(contract-call? .TransitionChain vote u1 true)

;; Vote NO
(contract-call? .TransitionChain vote u1 false)
```

**Returns**: `(ok true)` on successful vote

**Requirements**:
- Must be a registered voter
- Cannot vote twice on the same proposal
- Voting period must be active

### 5. Execute a Passed Proposal

After the voting period ends, execute proposals that meet quorum and approval thresholds:

```clarity
(contract-call? .TransitionChain execute-proposal u1)
```

**Returns**: `(ok true)` if proposal passed and execution requirements met

**Execution Conditions**:
- Voting period has ended
- Total votes meet or exceed quorum (20% of registered voters)
- Approval percentage is at least 51%
- Proposal has not been previously executed

### 6. Release Funds

After execution, the proposer or contract owner can release escrowed funds:

```clarity
(contract-call? .TransitionChain release-funds
  u1  ;; proposal-id
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; recipient address
)
```

**Returns**: `(ok amount)` - the released escrow balance

**Authorization**: Only proposer or contract owner

## Contract Functions Documentation

### Public Functions

#### `register-voter`
Registers the caller as a voter with voting power of 1.

**Parameters**: None

**Returns**: `(ok true)` or error

**Errors**:
- `ERR-ALREADY-VOTED` if already registered

---

#### `create-proposal`
Creates a new renewable energy proposal.

**Parameters**:
- `title` (string-ascii 100): Proposal title
- `description` (string-ascii 500): Detailed description
- `carbon-reduction-target` (uint): Target percentage (1-100)
- `funding-amount` (uint): Required funding in microSTX

**Returns**: `(ok proposal-id)` or error

**Errors**:
- `ERR-INVALID-PARAMETERS` for invalid inputs

---

#### `fund-proposal`
Adds STX to a proposal's escrow balance.

**Parameters**:
- `proposal-id` (uint): Target proposal ID
- `amount` (uint): STX amount in microSTX

**Returns**: `(ok true)` or error

**Errors**:
- `ERR-PROPOSAL-NOT-FOUND`
- `ERR-INVALID-PARAMETERS`

---

#### `vote`
Casts a vote on an active proposal.

**Parameters**:
- `proposal-id` (uint): Target proposal ID
- `vote-yes` (bool): true for yes, false for no

**Returns**: `(ok true)` or error

**Errors**:
- `ERR-NOT-AUTHORIZED` if not registered
- `ERR-ALREADY-VOTED` if already voted on this proposal
- `ERR-PROPOSAL-ENDED` if voting period ended
- `ERR-PROPOSAL-NOT-FOUND`

---

#### `execute-proposal`
Marks a passed proposal as executed after voting ends.

**Parameters**:
- `proposal-id` (uint): Target proposal ID

**Returns**: `(ok true)` or error

**Errors**:
- `ERR-PROPOSAL-ACTIVE` if voting still ongoing
- `ERR-PROPOSAL-NOT-PASSED` if quorum or approval threshold not met
- `ERR-FUNDS-ALREADY-RELEASED` if already executed

---

#### `release-funds`
Transfers escrowed funds to recipient after execution.

**Parameters**:
- `proposal-id` (uint): Target proposal ID
- `recipient` (principal): STX recipient address

**Returns**: `(ok amount-released)` or error

**Authorization**: Contract owner or proposer only

**Errors**:
- `ERR-NOT-AUTHORIZED`
- `ERR-PROPOSAL-NOT-PASSED` if not executed
- `ERR-FUNDS-ALREADY-RELEASED`
- `ERR-INSUFFICIENT-FUNDS`

---

### Read-Only Functions

#### `get-proposal`
Retrieves complete proposal details.

**Parameters**: `proposal-id` (uint)

**Returns**: `(ok (some proposal-data))` or `(ok none)`

---

#### `get-proposal-escrow`
Gets escrow balance for a proposal.

**Parameters**: `proposal-id` (uint)

**Returns**: `(ok (some { escrow-balance: uint }))` or `(ok none)`

---

#### `has-voted`
Checks if a voter has voted on a proposal.

**Parameters**:
- `proposal-id` (uint)
- `voter` (principal)

**Returns**: `(ok true)` or `(ok false)`

---

#### `get-voter-info`
Retrieves voter registration and voting power.

**Parameters**: `voter` (principal)

**Returns**: `(ok (some { registered: bool, voting-power: uint }))` or `(ok none)`

---

#### `get-proposal-count`
Gets total number of proposals created.

**Parameters**: None

**Returns**: `(ok total-count)`

---

#### `get-total-voters`
Gets total number of registered voters.

**Parameters**: None

**Returns**: `(ok total-voters)`

---

#### `is-proposal-passed`
Determines if a proposal passed governance requirements.

**Parameters**: `proposal-id` (uint)

**Returns**: `(ok true)` or `(ok false)`

---

#### `get-voting-status`
Comprehensive voting statistics for a proposal.

**Parameters**: `proposal-id` (uint)

**Returns**:
```clarity
(ok {
  yes-votes: uint,
  no-votes: uint,
  total-votes: uint,
  required-quorum: uint,
  approval-percentage: uint,
  is-active: bool,
  has-passed: bool
})
```

## Deployment Guide

### Local Development (Clarinet)

1. Start Clarinet console:
   ```bash
   clarinet console
   ```

2. Deploy and interact with the contract in the REPL environment.

### Testnet Deployment

1. Configure your deployment account in `settings/Devnet.toml` and `settings/Testnet.toml`

2. Deploy to testnet:
   ```bash
   clarinet deployments apply -p testnet
   ```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Review and audit the contract thoroughly

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy to mainnet:
   ```bash
   clarinet deployments apply -p mainnet
   ```

4. Verify on [Stacks Explorer](https://explorer.stacks.co/)

**Important**: Ensure you have sufficient STX for deployment fees.

## Security Considerations

### Audit Recommendations

- **Third-Party Audit**: Obtain professional security audit before mainnet deployment
- **Testing**: Comprehensive unit and integration testing required
- **Access Control**: Verify authorization checks in all sensitive functions
- **Fund Management**: Review escrow and fund release mechanisms

### Known Security Features

1. **Authorization Checks**:
   - Voter registration required before voting
   - Fund release restricted to proposer or contract owner
   - Double-voting prevention

2. **Input Validation**:
   - Carbon reduction targets limited to 1-100%
   - Non-empty titles and descriptions required
   - Positive funding amounts enforced

3. **State Management**:
   - Execution state prevents double-execution
   - Funds-released flag prevents duplicate releases
   - Voting period enforcement

4. **Escrow Protection**:
   - Funds locked until proposal execution
   - Only released to specified recipient
   - Balance tracking prevents over-withdrawal

### Potential Risks

- **Governance Attack**: Low voter participation could enable minority control
- **Economic Attack**: Large funders have no special voting privileges (one person, one vote)
- **Time Dependency**: Block time variations could affect voting period duration
- **Contract Upgradability**: Contract is immutable once deployed; bugs cannot be fixed

### Best Practices for Users

- **Voter Registration**: Register before proposal creation to participate
- **Proposal Review**: Thoroughly review proposals before voting or funding
- **Escrow Awareness**: Understand that funds are locked until proposal execution
- **Timing**: Monitor voting periods and execute proposals promptly after passage
- **Address Verification**: Double-check recipient addresses when releasing funds

## Project Structure

```
TransitionChain/
├── README.md
├── .gitignore
└── TransitionChain_contract/
    ├── Clarinet.toml          # Clarinet configuration
    ├── package.json           # Node.js dependencies
    ├── tsconfig.json          # TypeScript configuration
    ├── vitest.config.js       # Test configuration
    ├── contracts/
    │   └── TransitionChain.clar   # Main smart contract
    ├── tests/                 # Contract tests
    ├── settings/              # Network configurations
    │   ├── Devnet.toml
    │   ├── Testnet.toml
    │   └── Mainnet.toml
    └── .vscode/               # VSCode settings
```

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass: `clarinet test`
5. Submit a pull request with detailed description

## License

This project is available for use under standard open-source practices. Review the license file for specific terms.

## Support

For issues, questions, or contributions:
- Open an issue in the repository
- Review existing documentation
- Check Stacks blockchain documentation: https://docs.stacks.co/

## Acknowledgments

Built on the Stacks blockchain, leveraging Clarity smart contract language for secure, predictable smart contract execution focused on renewable energy governance and community-driven climate action.
