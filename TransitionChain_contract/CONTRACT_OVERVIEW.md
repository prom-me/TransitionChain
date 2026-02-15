# TransitionChain Smart Contract

## Overview
TransitionChain is a renewable transition governance contract that enables community voting on clean power adoption and carbon reduction targets with escrow-locked implementation funding.

## Key Features

### 1. **Voter Registration**
- Community members can register as voters
- Each voter receives 1 voting power unit
- Tracks total number of registered voters for quorum calculations

### 2. **Proposal Creation**
- Anyone can create proposals for renewable energy transitions
- Each proposal includes:
  - Title and description
  - Carbon reduction target (percentage)
  - Funding amount needed (in STX)
  - Automatic voting period (1440 blocks ≈ 10 days)

### 3. **Escrow Funding System**
- Community members can fund proposals by locking STX in escrow
- Funds are held by the contract until proposal passes
- Multiple contributors can fund the same proposal
- Funds are only released after successful execution

### 4. **Community Voting**
- Registered voters can vote yes/no on proposals
- Each voter can only vote once per proposal
- Voting power is weighted (currently 1 per voter)
- Voting must occur before the end block

### 5. **Proposal Execution**
- Proposals must meet quorum: 20% of registered voters
- Proposals must pass threshold: 51% approval
- Voting must be complete (past end-block)
- Can only be executed once

### 6. **Fund Release**
- Funds can only be released after proposal execution
- Only contract owner or proposer can release funds
- Funds are transferred to specified recipient
- Prevents double-spending with funds-released flag

## Contract Functions

### Public Functions

#### `register-voter()`
Register as a voter in the governance system.

#### `create-proposal(title, description, carbon-reduction-target, funding-amount)`
Create a new renewable energy transition proposal.

#### `fund-proposal(proposal-id, amount)`
Lock STX funds in escrow for a proposal.

#### `vote(proposal-id, vote-yes)`
Cast a vote on an active proposal.

#### `execute-proposal(proposal-id)`
Execute a passed proposal (after voting ends and quorum/threshold met).

#### `release-funds(proposal-id, recipient)`
Release escrowed funds to the implementation recipient.

### Read-Only Functions

- `get-proposal(proposal-id)` - Get full proposal details
- `get-proposal-escrow(proposal-id)` - Get escrow balance
- `has-voted(proposal-id, voter)` - Check if user voted
- `get-voter-info(voter)` - Get voter registration info
- `get-proposal-count()` - Total number of proposals
- `get-total-voters()` - Total registered voters
- `is-proposal-passed(proposal-id)` - Check if proposal passed
- `get-voting-status(proposal-id)` - Get detailed voting statistics

## Governance Parameters

- **Voting Period**: 1440 blocks (~10 days)
- **Quorum**: 20% of registered voters must participate
- **Pass Threshold**: 51% approval required

## Error Codes

- `u100` - Not authorized
- `u101` - Proposal not found
- `u102` - Already voted
- `u103` - Proposal voting ended
- `u104` - Proposal not passed
- `u105` - Insufficient funds
- `u106` - Funds already released
- `u107` - Proposal still active
- `u108` - Invalid parameters

## Workflow Example

1. Community members register as voters
2. Someone creates a proposal for solar panel installation with 30% carbon reduction target
3. Community funds the proposal with STX (locked in escrow)
4. Voters cast their votes during the 10-day period
5. After voting ends, if quorum and threshold met, proposal can be executed
6. Once executed, funds are released to the implementation team
7. Implementation team uses funds for the renewable energy project

## Security Features

- Escrow system prevents fund misuse
- One vote per voter per proposal
- Time-locked voting periods
- Authorization checks on fund release
- Prevents double execution/release
- Input validation on all parameters

## Testing

Run tests with:
```bash
npm install
npm test
```

## Deployment

Deploy using Clarinet:
```bash
clarinet deploy
```
