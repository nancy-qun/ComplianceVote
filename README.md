# ComplianceVote

Decentralized governance contract for industry protocols and compliance requirement voting with multi-stakeholder participation and enforcement oracles.

## Overview

ComplianceVote is a Clarity smart contract deployed on the Stacks blockchain that enables decentralized governance for compliance-related decisions. The system supports multiple stakeholder types with weighted voting, proposal lifecycle management, and enforcement oracle integration for executing passed compliance requirements.

## Features

### Multi-Stakeholder Governance
- Four distinct stakeholder categories with differentiated voting weights
- Regulator (weight: 100), Auditor (weight: 75), Enterprise (weight: 50), Community (weight: 25)
- Stakeholder registration and deactivation controlled by contract owner

### Proposal Management
- Create compliance proposals with title, description, and category
- Configurable voting period (default: ~10 days / 1440 blocks)
- Quorum-based voting requirements (default: 30%)
- Proposal states: Active, Passed, Rejected, Executed

### Weighted Voting System
- Votes weighted by stakeholder type
- One vote per stakeholder per proposal
- Real-time vote tallying with for/against tracking
- Automatic quorum calculation

### Enforcement Oracles
- Dedicated oracle registry for compliance enforcement
- Oracles can execute passed proposals
- Enforcement records with notes and timestamps
- Oracle activity tracking

### Administrative Controls
- Configurable voting period
- Adjustable quorum percentage
- Stakeholder and oracle management
- Owner-restricted administrative functions

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Default Voting Period | 1440 blocks (~10 days) |
| Default Quorum | 30% |

### Stakeholder Types and Weights

| Type | ID | Voting Weight |
|------|-----|---------------|
| Regulator | 1 | 100 |
| Auditor | 2 | 75 |
| Enterprise | 3 | 50 |
| Community | 4 | 25 |

### Proposal States

| State | ID | Description |
|-------|-----|-------------|
| Active | 1 | Voting in progress |
| Passed | 2 | Voting completed, quorum met, majority approved |
| Rejected | 3 | Voting completed, rejected or quorum not met |
| Executed | 4 | Passed proposal executed by oracle |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-PROPOSAL-NOT-FOUND | Specified proposal does not exist |
| u102 | ERR-ALREADY-VOTED | Stakeholder has already voted on proposal |
| u103 | ERR-VOTING-CLOSED | Voting period has ended |
| u104 | ERR-VOTING-STILL-ACTIVE | Voting period has not ended |
| u105 | ERR-NOT-STAKEHOLDER | Caller is not a registered stakeholder |
| u106 | ERR-INVALID-STAKEHOLDER-TYPE | Invalid stakeholder type specified |
| u107 | ERR-PROPOSAL-ALREADY-EXECUTED | Proposal has already been executed |
| u108 | ERR-QUORUM-NOT-REACHED | Quorum threshold not met |
| u109 | ERR-NOT-ORACLE | Caller is not a registered oracle |
| u110 | ERR-INVALID-PARAMETER | Invalid parameter value |
| u111 | ERR-ORACLE-ALREADY-EXISTS | Oracle already registered |
| u112 | ERR-ORACLE-NOT-FOUND | Specified oracle does not exist |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16.0.0 or higher)
- npm or yarn package manager

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/ComplianceVote.git
cd ComplianceVote
```

2. Install dependencies:
```bash
cd ComplianceVote_contract
npm install
```

3. Verify the installation:
```bash
clarinet check
```

## Usage Examples

### Stakeholder Management

Register a new stakeholder (contract owner only):
```clarity
;; Register a regulator (type 1)
(contract-call? .ComplianceVote register-stakeholder 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)

;; Register an auditor (type 2)
(contract-call? .ComplianceVote register-stakeholder 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG u2)

;; Register an enterprise (type 3)
(contract-call? .ComplianceVote register-stakeholder 'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC u3)
```

### Oracle Management

Register an enforcement oracle (contract owner only):
```clarity
(contract-call? .ComplianceVote register-oracle 'ST3AM1A56AK2C1XAFJ4115ZSV26EB49BVQ10MGCS0 "Compliance-Oracle-Primary")
```

### Proposal Lifecycle

Create a new compliance proposal (stakeholders only):
```clarity
(contract-call? .ComplianceVote create-proposal
    "Data Privacy Compliance Update"
    u"Implement GDPR-compliant data handling procedures across all enterprise systems. This includes data encryption at rest, consent management, and right-to-erasure capabilities."
    "DATA-PRIVACY"
    none)
```

Cast a vote on a proposal (stakeholders only):
```clarity
;; Vote in favor
(contract-call? .ComplianceVote vote u1 true)

;; Vote against
(contract-call? .ComplianceVote vote u1 false)
```

Finalize a proposal after voting ends:
```clarity
(contract-call? .ComplianceVote finalize-proposal u1)
```

Execute a passed proposal (oracles only):
```clarity
(contract-call? .ComplianceVote execute-proposal u1 u"Compliance requirements have been implemented and verified across all systems.")
```

### Read-Only Queries

```clarity
;; Get proposal details
(contract-call? .ComplianceVote get-proposal u1)

;; Check if voting is active
(contract-call? .ComplianceVote is-voting-active u1)

;; Check if quorum is reached
(contract-call? .ComplianceVote has-quorum u1)

;; Get stakeholder information
(contract-call? .ComplianceVote get-stakeholder 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get vote details
(contract-call? .ComplianceVote get-vote u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get current governance parameters
(contract-call? .ComplianceVote get-voting-period)
(contract-call? .ComplianceVote get-quorum-percentage)
```

## Contract Functions Documentation

### Public Functions

#### Stakeholder Management

| Function | Parameters | Access | Description |
|----------|------------|--------|-------------|
| `register-stakeholder` | `stakeholder: principal, stakeholder-type: uint` | Owner | Register a new stakeholder with specified type |
| `deactivate-stakeholder` | `stakeholder: principal` | Owner | Deactivate an existing stakeholder |

#### Oracle Management

| Function | Parameters | Access | Description |
|----------|------------|--------|-------------|
| `register-oracle` | `oracle: principal, name: string-ascii(64)` | Owner | Register a new enforcement oracle |
| `deactivate-oracle` | `oracle: principal` | Owner | Deactivate an existing oracle |

#### Proposal Management

| Function | Parameters | Access | Description |
|----------|------------|--------|-------------|
| `create-proposal` | `title: string-ascii(128), description: string-utf8(1024), compliance-category: string-ascii(64), execution-data: optional(buff 256)` | Stakeholder | Create a new compliance proposal |
| `vote` | `proposal-id: uint, vote-for: bool` | Stakeholder | Cast a vote on an active proposal |
| `finalize-proposal` | `proposal-id: uint` | Public | Finalize voting and determine outcome |
| `execute-proposal` | `proposal-id: uint, enforcement-notes: string-utf8(256)` | Oracle | Execute a passed proposal |

#### Governance Parameters

| Function | Parameters | Access | Description |
|----------|------------|--------|-------------|
| `update-voting-period` | `new-period: uint` | Owner | Update the voting period duration |
| `update-quorum-percentage` | `new-quorum: uint` | Owner | Update the quorum percentage (1-100) |

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `get-stakeholder` | `stakeholder: principal` | `optional tuple` | Get stakeholder details |
| `get-oracle` | `oracle: principal` | `optional tuple` | Get oracle details |
| `get-proposal` | `proposal-id: uint` | `optional tuple` | Get proposal details |
| `get-vote` | `proposal-id: uint, voter: principal` | `optional tuple` | Get vote record |
| `get-enforcement-record` | `proposal-id: uint, oracle: principal` | `optional tuple` | Get enforcement record |
| `get-proposal-count` | none | `uint` | Get total proposal count |
| `get-total-stakeholder-weight` | none | `uint` | Get combined weight of all active stakeholders |
| `get-voting-period` | none | `uint` | Get current voting period in blocks |
| `get-quorum-percentage` | none | `uint` | Get current quorum percentage |
| `is-stakeholder` | `address: principal` | `bool` | Check if address is active stakeholder |
| `is-oracle` | `address: principal` | `bool` | Check if address is active oracle |
| `is-voting-active` | `proposal-id: uint` | `bool` | Check if proposal voting is active |
| `has-quorum` | `proposal-id: uint` | `bool` | Check if proposal has reached quorum |
| `get-contract-owner` | none | `principal` | Get contract owner address |

## Deployment Guide

### Local Development (Clarinet Console)

1. Start the Clarinet console:
```bash
cd ComplianceVote_contract
clarinet console
```

2. The contract is automatically deployed. Test with:
```clarity
(contract-call? .ComplianceVote get-contract-owner)
```

### Testnet Deployment

1. Configure your deployment settings in `settings/Devnet.toml` or `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployment generate --testnet
clarinet deployment apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Update `settings/Mainnet.toml` with appropriate configuration

3. Deploy to mainnet:
```bash
clarinet deployment generate --mainnet
clarinet deployment apply --mainnet
```

### Post-Deployment Setup

After deployment, the contract owner should:

1. Register enforcement oracles
2. Register initial stakeholders across all categories
3. Configure voting period and quorum if defaults are not suitable

## Testing

Run the test suite:
```bash
cd ComplianceVote_contract
npm test
```

Run tests with coverage:
```bash
npm run test:coverage
```

## Security Considerations

### Access Control
- Administrative functions are restricted to the contract owner
- Stakeholder and oracle status is verified before all privileged operations
- Votes can only be cast by active stakeholders

### Voting Integrity
- Each stakeholder can only vote once per proposal
- Votes cannot be changed after submission
- Voting is only allowed during the active voting period
- Quorum requirements prevent low-participation decisions

### Oracle Security
- Only registered active oracles can execute proposals
- Enforcement records provide audit trail
- Oracle activity is tracked for accountability

### Recommendations

1. **Multi-signature Ownership**: Consider implementing a multi-signature scheme for contract ownership to prevent single points of failure

2. **Timelock for Parameter Changes**: Consider adding time delays for governance parameter updates

3. **Oracle Diversity**: Register multiple independent oracles to prevent centralization of enforcement

4. **Regular Audits**: Conduct regular security audits, especially before mainnet deployment

5. **Stakeholder Verification**: Implement off-chain verification processes for stakeholder registration

## Project Structure

```
ComplianceVote/
├── README.md
├── .gitignore
└── ComplianceVote_contract/
    ├── Clarinet.toml
    ├── package.json
    ├── tsconfig.json
    ├── vitest.config.js
    ├── contracts/
    │   └── ComplianceVote.clar
    ├── settings/
    │   ├── Devnet.toml
    │   ├── Testnet.toml
    │   └── Mainnet.toml
    └── tests/
        └── ComplianceVote.test.ts
```

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/new-feature`)
3. Commit your changes (`git commit -am 'Add new feature'`)
4. Push to the branch (`git push origin feature/new-feature`)
5. Create a Pull Request

## Support

For questions and support, please open an issue in the GitHub repository.
