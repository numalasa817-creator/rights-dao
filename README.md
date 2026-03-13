
## 🌍 Mission

To create a transparent, decentralized platform where human rights violations can be reported, verified, and tracked without censorship or central authority interference. Every report becomes part of an immutable record that serves as evidence for accountability and justice.

## ✨ Features

### 📝 Immutable Reporting System
- Submit detailed human rights violation reports
- Evidence hash storage for document integrity
- Location and category tracking
- Stake-based submission to prevent spam

### 🗳️ Community Verification
- Peer-to-peer verification system
- Stake-weighted voting mechanism  
- Time-bound voting periods (~1 week)
- Dispute resolution through community consensus

### 🏆 Reputation System
- Dynamic reputation scoring based on activity
- Rewards for verified reports and participation
- Penalties for disputed or false reports
- Transparent scoring algorithm

### 🏛️ DAO Governance
- Decentralized proposal system
- Community-driven parameter changes
- Treasury management
- Emergency pause functionality

## 🏗️ Architecture

### Smart Contract Structure

```
human-rights-tracker.clar (414 lines)
├── Constants & Error Codes
├── Data Structures
│   ├── Reports Map
│   ├── User Reputation Map
│   ├── Votes Map
│   ├── Categories Map
│   └── Proposals Map
├── Helper Functions
│   ├── Reputation Calculation
│   ├── Reputation Updates
│   └── Category Statistics
├── Public Functions
│   ├── submit-report
│   ├── vote-on-report
│   ├── finalize-report
│   ├── create-proposal
│   └── toggle-pause
└── Read-Only Functions
    ├── get-report
    ├── get-user-reputation
    ├── get-category-stats
    └── get-system-stats
```

### Data Models

#### Report Structure
```clarity
{
  reporter: principal,
  title: (string-ascii 100),
  description: (string-ascii 500),
  location: (string-ascii 100),
  category: (string-ascii 50),
  evidence-hash: (string-ascii 64),
  stake: uint,
  status: uint, // 0=pending, 1=verified, 2=disputed, 3=rejected
  created-at: uint,
  verified-votes: uint,
  disputed-votes: uint,
  voting-deadline: uint
}
```

#### User Reputation
```clarity
{
  reports-submitted: uint,
  verified-reports: uint,
  disputed-reports: uint,
  votes-cast: uint,
  reputation-score: uint,
  total-staked: uint
}
```

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- [Node.js](https://nodejs.org/) for testing
- STX tokens for staking

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd rights-dao
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

## 📖 Usage Guide

### 1. Submitting a Report

```clarity
(contract-call? .human-rights-tracker submit-report
  "Report Title"
  "Detailed description of the violation..."
  "Location/Region"
  "Category"
  "evidence-hash-sha256"
  u1000000) ;; 1 STX stake
```

**Requirements:**
- Minimum stake: 1 STX (1,000,000 microSTX)
- Title: Max 100 characters
- Description: Max 500 characters
- Location: Max 100 characters
- Category: Max 50 characters
- Evidence hash: 64 characters (SHA-256)

### 2. Voting on Reports

```clarity
(contract-call? .human-rights-tracker vote-on-report
  u1      ;; report-id
  true    ;; true=verify, false=dispute
  u100000) ;; 0.1 STX stake
```

**Requirements:**
- Minimum stake: 0.1 STX (100,000 microSTX)
- Must vote within the voting period (1008 blocks ≈ 1 week)
- One vote per user per report

### 3. Finalizing Reports

```clarity
(contract-call? .human-rights-tracker finalize-report u1)
```

**Requirements:**
- Voting period must be ended
- Minimum 5 votes required
- Report status becomes verified or disputed based on majority

### 4. Checking Report Status

```clarity
(contract-call? .human-rights-tracker get-report u1)
```

### 5. Viewing User Reputation

```clarity
(contract-call? .human-rights-tracker get-user-reputation 'SP1ABCD...)
```

## 📊 System Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| Min Report Stake | 1 STX | Minimum stake to submit a report |
| Min Vote Stake | 0.1 STX | Minimum stake to vote |
| Voting Period | 1008 blocks | ~1 week voting duration |
| Verification Threshold | 5 votes | Minimum votes to finalize |

## 🏛️ Governance

### Creating Proposals
```clarity
(contract-call? .human-rights-tracker create-proposal
  "Proposal Title"
  "Proposal Description"
  u0) ;; 0=parameter change, 1=fund allocation, 2=admin action
```

### Proposal Types
- **0**: Parameter Changes (stake amounts, voting periods)
- **1**: Fund Allocation (treasury management)
- **2**: Administrative Actions (emergency measures)

## 🔒 Security Features

### Access Controls
- Owner-only emergency pause function
- Stake requirements prevent spam
- Time-locked voting prevents rushed decisions

### Economic Incentives
- Staking mechanism ensures skin in the game
- Reputation system rewards good actors
- Slashing for malicious behavior

### Data Integrity
- Immutable reports once submitted
- Evidence hash verification
- Transparent voting records

## 🧪 Testing

The contract includes comprehensive test coverage:

```bash
# Run all tests
npm test

# Check specific functionality
clarinet console
```

### Test Categories
- Report submission and validation
- Voting mechanics and edge cases
- Reputation calculation accuracy  
- Governance proposal lifecycle
- Access control enforcement

## 📈 Analytics & Insights

The system tracks various metrics:

### System-wide Statistics
- Total reports submitted
- Total verified reports
- Treasury balance
- System pause status

### Category Analytics
- Reports per category
- Verification rates by category
- Dispute patterns

### User Analytics
- Individual reputation scores
- Participation rates
- Stake contributions

## 🛠️ Development

### Project Structure
```
rights-dao/
├── contracts/
│   └── human-rights-tracker.clar
├── tests/
│   └── human-rights-tracker.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

### Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

### Code Style
- Follow Clarity best practices
- Use descriptive function names
- Add comprehensive comments
- Include error handling

## 🌐 Deployment

### Testnet Deployment
```bash
clarinet publish --testnet
```

### Mainnet Deployment
```bash
clarinet publish --mainnet
```

## 📜 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🤝 Community

- **Discord**: [Join our community](https://discord.gg/rightsDAO)
- **Twitter**: [@RightsDAO](https://twitter.com/RightsDAO)
- **GitHub**: [Report issues](https://github.com/rights-dao/issues)

## 🔗 Links

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language](https://clarity-lang.org/)
- [Clarinet Tools](https://github.com/hirosystems/clarinet)

---

**⚠️ Disclaimer**: This system is for legitimate human rights reporting. Users are responsible for accurate reporting and following applicable laws. False reports may result in reputation penalties and loss of staked tokens.

**🛡️ Security**: While the blockchain provides immutability, users should verify information independently and use secure practices when handling sensitive data.