# ResearcherScore

A decentralized reputation system for security researchers built on the Stacks blockchain. This smart contract tracks vulnerability finding accuracy, responsible disclosure compliance, and bounty quality with a multi-judge verification system to ensure objective reputation scoring.

## Overview

ResearcherScore provides a transparent and immutable reputation system for security researchers participating in bug bounty programs. By leveraging blockchain technology and a multi-judge verification mechanism, it creates an objective measure of researcher credibility based on their track record of vulnerability discoveries, disclosure practices, and bounty earnings.

## Features

- **Multi-Judge Verification System**: Requires minimum 3 judge verifications before finalizing bounty assessments
- **Comprehensive Reputation Tracking**: Monitors accuracy rates, disclosure compliance, and bounty values
- **Objective Scoring Algorithm**: Calculates reputation scores based on weighted metrics (0-100 scale)
- **Immutable Record Keeping**: All submissions and verifications permanently recorded on the Stacks blockchain
- **Judge Management**: Contract owner can add/remove judges to maintain quality control
- **Transparent Metrics**: Public read-only functions for querying researcher profiles and bounty data

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest

### Reputation Score Calculation

The reputation score (0-100) is calculated using three weighted components:

1. **Accuracy Score** (0-40 points): Percentage of accurate vulnerability findings
2. **Compliance Score** (0-30 points): Percentage of reports with responsible disclosure
3. **Bounty Quality Score** (0-30 points): Total bounty value earned (capped at 10,000 STX)

Formula:
```
Reputation Score = (Accurate Findings / Total Vulnerabilities × 40) +
                   (Compliant Disclosures / Total Vulnerabilities × 30) +
                   (min(Total Bounty Value, 10000) / 10000 × 30)
```

### Data Structures

#### Researcher Profile
```clarity
{
    total-vulnerabilities: uint,
    accurate-findings: uint,
    false-positives: uint,
    disclosure-compliance-count: uint,
    disclosure-violations: uint,
    total-bounty-value: uint,
    reputation-score: uint,
    last-updated: uint
}
```

#### Bounty Submission
```clarity
{
    researcher: principal,
    severity: (string-ascii 10),
    bounty-value: uint,
    disclosed-responsibly: bool,
    accuracy-verified: bool,
    verification-count: uint,
    submitted-at: uint
}
```

#### Judge Profile
```clarity
{
    active: bool,
    verifications-count: uint,
    added-at: uint
}
```

### Constants

- `min-verifications`: 3 (minimum judge verifications required)
- Error codes: 100-108 for various validation failures

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ResearcherScore
```

2. Install dependencies:
```bash
cd ResearcherScore_contract
npm install
```

3. Verify installation:
```bash
clarinet --version
```

## Usage Examples

### Deploying the Contract

```bash
cd ResearcherScore_contract
clarinet integrate
```

### Running Tests

Execute the test suite:
```bash
npm test
```

Run tests with coverage and cost analysis:
```bash
npm run test:report
```

Watch mode for continuous testing:
```bash
npm run test:watch
```

### Interacting with the Contract

#### As Contract Owner

**Add a judge:**
```clarity
(contract-call? .ResearcherScore add-judge 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

**Remove a judge:**
```clarity
(contract-call? .ResearcherScore remove-judge 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### As Researcher

**Submit a bounty/vulnerability report:**
```clarity
(contract-call? .ResearcherScore submit-bounty "critical" u5000 true)
```

Parameters:
- `severity`: "critical", "high", "medium", or "low"
- `bounty-value`: Amount in micro-STX
- `disclosed-responsibly`: true/false for responsible disclosure

#### As Judge

**Verify a bounty submission:**
```clarity
(contract-call? .ResearcherScore verify-bounty u1 true true)
```

Parameters:
- `bounty-id`: The bounty ID to verify
- `is-accurate`: Whether the vulnerability finding is accurate
- `is-compliant`: Whether responsible disclosure was followed

#### Query Functions

**Get researcher profile:**
```clarity
(contract-call? .ResearcherScore get-researcher 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

**Get bounty details:**
```clarity
(contract-call? .ResearcherScore get-bounty u1)
```

**Calculate reputation score:**
```clarity
(contract-call? .ResearcherScore calculate-reputation-score 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

**Check if address is active judge:**
```clarity
(contract-call? .ResearcherScore is-active-judge 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

**Get bounty verification:**
```clarity
(contract-call? .ResearcherScore get-bounty-verification u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

**Get next bounty ID:**
```clarity
(contract-call? .ResearcherScore get-next-bounty-id)
```

## Contract Functions Documentation

### Public Functions

#### add-judge
```clarity
(define-public (add-judge (judge principal)))
```
Adds a new judge to the verification system. Only callable by contract owner.

**Returns:** `(ok true)` on success

**Error Codes:**
- `u100`: Caller is not contract owner
- `u102`: Judge already exists

---

#### remove-judge
```clarity
(define-public (remove-judge (judge principal)))
```
Deactivates a judge (sets active status to false). Only callable by contract owner.

**Returns:** `(ok true)` on success

**Error Codes:**
- `u100`: Caller is not contract owner

---

#### submit-bounty
```clarity
(define-public (submit-bounty (severity (string-ascii 10)) (bounty-value uint) (disclosed-responsibly bool)))
```
Submits a new vulnerability report/bounty for verification.

**Parameters:**
- `severity`: Vulnerability severity level
- `bounty-value`: Bounty amount in micro-STX
- `disclosed-responsibly`: Whether responsible disclosure practices were followed

**Returns:** `(ok bounty-id)` - The ID of the created bounty

**Error Codes:**
- `u108`: Bounty ID already exists (rare edge case)

---

#### verify-bounty
```clarity
(define-public (verify-bounty (bounty-id uint) (is-accurate bool) (is-compliant bool)))
```
Allows a judge to verify a bounty submission. When minimum verifications (3) are reached, automatically finalizes the bounty and updates researcher stats.

**Parameters:**
- `bounty-id`: The bounty to verify
- `is-accurate`: Whether the vulnerability finding is accurate
- `is-compliant`: Whether responsible disclosure was followed

**Returns:** `(ok true)` on success

**Error Codes:**
- `u101`: Caller is not an active judge
- `u105`: Judge has already verified this bounty
- `u107`: Invalid bounty ID

---

### Read-Only Functions

#### get-researcher
```clarity
(define-read-only (get-researcher (researcher principal)))
```
Retrieves complete researcher profile.

**Returns:** `(ok (some profile))` or `(ok none)` if researcher not found

---

#### get-judge
```clarity
(define-read-only (get-judge (judge principal)))
```
Retrieves judge information.

**Returns:** `(ok (some judge-data))` or `(ok none)` if not found

---

#### get-bounty
```clarity
(define-read-only (get-bounty (bounty-id uint)))
```
Retrieves bounty details.

**Returns:** `(ok (some bounty-data))` or `(ok none)` if not found

---

#### get-bounty-verification
```clarity
(define-read-only (get-bounty-verification (bounty-id uint) (judge principal)))
```
Retrieves a specific judge's verification for a bounty.

**Returns:** `(ok (some verification-data))` or `(ok none)` if not found

---

#### is-active-judge
```clarity
(define-read-only (is-active-judge (judge principal)))
```
Checks if an address is an active judge.

**Returns:** `(ok true)` or `(ok false)`

---

#### calculate-reputation-score
```clarity
(define-read-only (calculate-reputation-score (researcher principal)))
```
Calculates the current reputation score for a researcher based on their track record.

**Returns:** `(ok score)` where score is 0-100

---

#### get-next-bounty-id
```clarity
(define-read-only (get-next-bounty-id))
```
Returns the next bounty ID that will be assigned.

**Returns:** `(ok uint)`

---

### Private Functions

#### finalize-bounty
```clarity
(define-private (finalize-bounty (bounty-id uint)))
```
Automatically called when a bounty reaches minimum verifications. Counts judge votes and updates researcher statistics.

---

#### count-verifications
```clarity
(define-private (count-verifications (bounty-id uint)))
```
Counts accurate and compliant verifications for a bounty.

---

#### update-reputation-score
```clarity
(define-private (update-reputation-score (researcher principal)))
```
Recalculates and updates a researcher's reputation score.

---

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
cd ResearcherScore_contract
clarinet console
```

2. Deploy and test in the REPL:
```clarity
(contract-call? .ResearcherScore add-judge tx-sender)
(contract-call? .ResearcherScore submit-bounty "high" u1000 true)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Review and configure `settings/Mainnet.toml`

2. Ensure thorough testing on testnet first

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

4. Verify the deployment and contract address

### Post-Deployment Steps

1. **Add initial judges**: The contract owner should add trusted judges immediately after deployment
2. **Announce contract address**: Share the contract principal with bug bounty platforms
3. **Monitor activity**: Track initial submissions and verifications
4. **Audit**: Consider getting the contract audited before significant use

## Security Notes

### Trust Assumptions

- **Contract Owner**: Has significant power to add/remove judges. Should be a multisig or DAO-controlled address in production.
- **Judge Integrity**: The system relies on judges making honest, accurate assessments. Implement judge vetting procedures.
- **Finality**: Once a bounty is finalized (3+ verifications), the results are permanent and cannot be changed.

### Known Limitations

1. **Simplified Vote Counting**: The `count-verifications` function currently returns placeholder values. In production, this should iterate through all judge verifications for accurate vote tallies.

2. **No Judge Removal History**: Removing a judge sets them inactive but doesn't prevent their previous verifications from counting.

3. **No Dispute Mechanism**: Once minimum verifications are reached and bounty is finalized, there's no built-in appeals process.

4. **Integer Division**: Reputation score calculations use integer division, which may truncate decimal values.

5. **No Token Staking**: Judges don't stake tokens, so there's no economic penalty for malicious behavior beyond removal.

### Best Practices

- **Judge Selection**: Only add judges with proven expertise and integrity
- **Regular Auditing**: Monitor judge verification patterns for anomalies
- **Minimum Verification Threshold**: The 3-judge minimum balances speed with accuracy; consider adjusting based on use case
- **Contract Owner Security**: Use hardware wallet or multisig for owner account
- **Gradual Rollout**: Start with small bounties and expand as system proves reliable

### Error Handling

All public functions return proper error codes. Always check return values:

```clarity
(match (contract-call? .ResearcherScore submit-bounty "high" u1000 true)
    success (print "Bounty submitted successfully")
    error (print (concat "Error: " (to-string error)))
)
```

### Gas Considerations

- Bounty submission: Low cost
- Verification: Low cost
- Finalization (automatic on 3rd verification): Medium cost due to researcher stat updates
- Read-only queries: No gas cost

## License

This project is open source. Please review the LICENSE file for details.

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with clear description

## Support

For questions, issues, or suggestions:
- Open an issue on GitHub
- Review existing documentation
- Check the Clarity language documentation: https://docs.stacks.co/clarity/

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem tools.
