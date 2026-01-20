# AquaProve

Tokenized water quality verification system built on Stacks blockchain. AquaProve leverages decentralized oracles for on-chain purity and source verification, enabling transparent and trustless water quality certification.

## Overview

AquaProve provides a decentralized solution for water quality verification by tokenizing quality data as NFT certificates. The system uses a multi-oracle consensus mechanism to ensure data integrity and reliability, rewarding participants with AQUA governance tokens.

## Features

- **NFT Water Quality Certificates**: Each verified water quality assessment is minted as a non-fungible token (water-quality-certificate)
- **Decentralized Oracle Network**: Multiple oracles submit verification data, requiring minimum consensus (2+ oracles) for certificate issuance
- **AQUA Governance Token**: Fungible token (aqua-token) rewarding participants for verified certifications
- **Water Source Registry**: On-chain registration of water sources with location hashing for privacy
- **Purity Grading System**: Four-tier grading system (excellent, good, acceptable, poor) based on purity levels
- **Certificate Validity Period**: Time-limited certificates (~7 days / 1008 blocks) requiring renewal
- **Oracle Reputation Tracking**: Oracle performance metrics including reputation scores and verification counts
- **Transferable Certificates**: NFT certificates can be transferred between principals
- **Admin Controls**: Contract pause/unpause functionality for emergency situations

## Technical Specifications

| Specification | Value |
|--------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Minimum Oracle Consensus | 2 oracles |
| Verification Validity | 1008 blocks (~7 days) |
| Purity Scale | 0 - 1,000,000 (parts per million) |

### Purity Level Thresholds

| Grade | Minimum Purity Level |
|-------|---------------------|
| Excellent | 950,000 |
| Good | 800,000 |
| Acceptable | 600,000 |
| Poor | < 600,000 |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks permission |
| u101 | ERR-ORACLE-NOT-REGISTERED | Oracle not in registry |
| u102 | ERR-INVALID-DATA | Data validation failed |
| u103 | ERR-CERTIFICATE-NOT-FOUND | Certificate does not exist |
| u104 | ERR-ALREADY-VERIFIED | Oracle already submitted verification |
| u105 | ERR-INSUFFICIENT-ORACLES | Not enough oracle submissions |
| u106 | ERR-SOURCE-NOT-FOUND | Water source not registered |
| u107 | ERR-ORACLE-ALREADY-REGISTERED | Oracle already exists |
| u108 | ERR-INVALID-PURITY-LEVEL | Purity value out of range |
| u109 | ERR-VERIFICATION-EXPIRED | Certificate has expired |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (for testing)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/AquaProve.git
cd AquaProve
```

2. Install dependencies:
```bash
cd AquaProve_contract
npm install
```

3. Verify the installation:
```bash
clarinet check
```

## Usage Examples

### Register a Water Source

```clarity
;; Register a new water source
(contract-call? .AquaProve register-water-source
  "Mountain Spring Alpha"
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
  "natural-spring"
)
;; Returns: (ok u1) - the source ID
```

### Request Water Quality Verification

```clarity
;; Request verification for source ID 1
(contract-call? .AquaProve request-verification u1)
;; Returns: (ok u1) - the certificate ID for tracking
```

### Oracle Submits Verification Data

```clarity
;; Oracle submits water quality data
(contract-call? .AquaProve submit-oracle-verification
  u1       ;; certificate-id
  u920000  ;; purity-level (92% pure)
  u70      ;; ph-level (pH 7.0)
  u5       ;; contaminant-count
)
;; Returns: (ok u1) - current oracle submission count
```

### Finalize Verification and Mint Certificate

```clarity
;; After minimum oracle consensus is reached
(contract-call? .AquaProve finalize-verification u1)
;; Returns: (ok u1) - certificate ID
;; Mints NFT to requester and awards 100 AQUA tokens
```

### Query Certificate Information

```clarity
;; Get certificate details
(contract-call? .AquaProve get-certificate u1)

;; Check if certificate is valid (not expired)
(contract-call? .AquaProve is-certificate-valid u1)

;; Get purity grade
(contract-call? .AquaProve get-certificate-grade u1)
;; Returns: (some "excellent"), (some "good"), (some "acceptable"), or (some "poor")
```

### Transfer Certificate

```clarity
;; Transfer certificate to another principal
(contract-call? .AquaProve transfer-certificate u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Contract Functions Documentation

### Admin Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-oracle` | `oracle: principal, name: string-ascii` | Register a new oracle (owner only) |
| `deactivate-oracle` | `oracle: principal` | Deactivate an oracle (owner only) |
| `pause-contract` | - | Pause contract operations (owner only) |
| `unpause-contract` | - | Resume contract operations (owner only) |

### Public Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-water-source` | `name, location-hash, source-type` | Register a new water source |
| `request-verification` | `source-id: uint` | Initiate verification process |
| `submit-oracle-verification` | `certificate-id, purity-level, ph-level, contaminant-count` | Oracle submits verification data |
| `finalize-verification` | `certificate-id: uint` | Complete verification and mint NFT |
| `transfer-certificate` | `certificate-id, recipient` | Transfer certificate ownership |
| `renew-certificate` | `certificate-id: uint` | Initiate certificate renewal |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-certificate` | `certificate-id: uint` | Certificate details |
| `get-water-source` | `source-id: uint` | Water source details |
| `get-oracle` | `oracle: principal` | Oracle details |
| `get-pending-verification` | `certificate-id: uint` | Pending verification status |
| `is-certificate-valid` | `certificate-id: uint` | Boolean validity check |
| `get-certificate-grade` | `certificate-id: uint` | Purity grade string |
| `get-oracle-verification` | `certificate-id, oracle` | Individual oracle submission |
| `get-total-certificates` | - | Total certificates issued |
| `get-total-oracles` | - | Total registered oracles |
| `get-total-sources` | - | Total water sources |
| `is-paused` | - | Contract pause state |
| `get-certificate-owner` | `certificate-id: uint` | NFT owner principal |
| `is-source-owner` | `owner, source-id` | Verify source ownership |

## Deployment Guide

### Local Development (Devnet)

1. Start a local Clarinet console:
```bash
cd AquaProve_contract
clarinet console
```

2. The contract will be automatically deployed to the devnet environment.

### Testnet Deployment

1. Configure your Clarinet.toml with testnet settings:
```toml
[project]
name = "AquaProve"
requirements = []

[[project.cache_location]]
path = ".cache"

[contracts.AquaProve]
path = "contracts/AquaProve.clar"
```

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure all tests pass:
```bash
npm test
```

2. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully, then apply:
```bash
clarinet deployments apply --mainnet
```

## Testing

Run the test suite:
```bash
cd AquaProve_contract
npm test
```

Run tests with coverage:
```bash
npm run test:coverage
```

## Security Notes

### Access Control

- Only the contract owner (deployer) can register and deactivate oracles
- Only the contract owner can pause/unpause the contract
- Certificate transfers require ownership verification
- Certificate renewal requires ownership verification

### Oracle Security

- Oracles must be pre-registered by the contract owner
- Each oracle can only submit one verification per certificate
- Minimum of 2 oracles required for consensus (configurable via MIN-ORACLE-CONSENSUS)
- Oracle reputation scores track performance

### Data Validation

- Purity levels are validated to not exceed 1,000,000 (100%)
- Water sources must exist before verification requests
- Certificates have expiration blocks to ensure data freshness

### Best Practices

1. **Oracle Selection**: Carefully vet oracles before registration; compromised oracles can submit false data
2. **Location Privacy**: Use hashed location data (32-byte buffer) to protect sensitive source locations
3. **Certificate Expiration**: Monitor certificate expiration blocks and renew before expiry
4. **Pause Mechanism**: Use contract pause functionality in case of detected vulnerabilities

### Audit Recommendations

Before mainnet deployment:
- Conduct a professional security audit
- Perform extensive testnet testing
- Verify oracle infrastructure security
- Test edge cases for all consensus scenarios

## Architecture

```
AquaProve Contract
|
|-- Token Definitions
|   |-- water-quality-certificate (NFT)
|   |-- aqua-token (Fungible Token)
|
|-- Data Maps
|   |-- oracles (Oracle registry)
|   |-- water-sources (Source registry)
|   |-- certificates (Issued certificates)
|   |-- oracle-verifications (Individual submissions)
|   |-- pending-verifications (Aggregation data)
|   |-- source-owners (Ownership mapping)
|
|-- Verification Flow
    1. register-water-source (User)
    2. request-verification (User)
    3. submit-oracle-verification (Multiple Oracles)
    4. finalize-verification (Anyone, after consensus)
```

## License

This project is licensed under the MIT License.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Open a Pull Request

## Support

For questions and support, please open an issue in the GitHub repository.
