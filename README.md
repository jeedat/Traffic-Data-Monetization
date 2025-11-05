# Traffic Data Monetization Smart Contract

A decentralized marketplace for buying and selling traffic data on the Stacks blockchain. Enables data providers to monetize their traffic datasets while buyers gain time-based access through secure, transparent transactions.

## 🎯 Overview

This Clarity smart contract facilitates a peer-to-peer traffic data marketplace where:
- **Providers** register and monetize traffic datasets
- **Buyers** purchase time-limited access to data
- **Platform** earns configurable fees (default 5%)

## ✨ Key Features

### Core Functionality
- **Dataset Registration** - Providers list traffic data with metadata and pricing
- **Secure Purchases** - STX-based payments with automatic fee distribution
- **Time-Based Access** - Configurable access duration with expiration tracking
- **Access Verification** - Built-in functions to validate buyer permissions

### Advanced Features
- **Dynamic Pricing** - Providers can update prices anytime
- **Activity Toggle** - Activate/deactivate datasets
- **Statistics Tracking** - Comprehensive analytics for providers and buyers
- **Reputation System** - Provider reputation scores based on sales
- **Revenue Analytics** - Platform-wide revenue tracking

## 🔧 Technical Specifications

### Constants
- **Minimum Price**: 1 STX (1,000,000 microSTX)
- **Maximum Price**: 1,000,000 STX
- **Default Platform Fee**: 5%
- **Maximum Duration**: ~1 year (52,560 blocks)

### Error Codes
| Code | Error | Description |
|------|-------|-------------|
| u100 | `err-owner-only` | Caller is not contract owner |
| u101 | `err-not-found` | Dataset does not exist |
| u102 | `err-unauthorized` | Insufficient permissions |
| u103 | `err-insufficient-funds` | Not enough STX balance |
| u104 | `err-already-exists` | Dataset ID conflict |
| u105 | `err-expired` | Access period has expired |
| u106 | `err-invalid-price` | Price outside valid range |
| u107 | `err-invalid-duration` | Duration invalid |
| u108 | `err-invalid-input` | Input validation failed |

## 📝 Usage Guide

### For Data Providers

#### 1. Register a Dataset
```clarity
(contract-call? .traffic-data register-dataset
  "Highway A1 Traffic Flow"
  "Real-time traffic data from Highway A1, updated every 5 minutes"
  u5000000  ;; 5 STX
  "Los Angeles, CA"
  "a7b3c9d1e2f4g5h6i7j8k9l0m1n2o3p4q5r6s7t8u9v0w1x2y3z4a5b6c7d8e9f0"
)
```

#### 2. Update Dataset Price
```clarity
(contract-call? .traffic-data update-dataset-price
  u1  ;; dataset-id
  u7000000  ;; New price: 7 STX
)
```

#### 3. Toggle Dataset Status
```clarity
(contract-call? .traffic-data toggle-dataset-status u1)
```

### For Data Buyers

#### 1. Purchase Access
```clarity
(contract-call? .traffic-data purchase-access
  u1  ;; dataset-id
  u144  ;; duration: ~1 day (144 blocks)
)
```

#### 2. Check Access Status
```clarity
(contract-call? .traffic-data check-access tx-sender u1)
```

#### 3. View Dataset Details
```clarity
(contract-call? .traffic-data get-dataset u1)
```

### Read-Only Functions

#### Get Provider Statistics
```clarity
(contract-call? .traffic-data get-provider-stats 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Get Buyer Statistics
```clarity
(contract-call? .traffic-data get-buyer-stats 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Calculate Fee Breakdown
```clarity
(contract-call? .traffic-data calculate-fees u5000000)
;; Returns: { platform-fee: u250000, provider-amount: u4750000 }
```

#### Get Platform Configuration
```clarity
(contract-call? .traffic-data get-config)
```

## 🔒 Security Features

- **Input Validation**: All user inputs are validated before processing
- **Access Control**: Owner-only functions for platform management
- **Self-Purchase Prevention**: Providers cannot buy their own datasets
- **Bounds Checking**: Price and duration limits enforced
- **String Validation**: Non-empty string requirements
- **Hash Verification**: 64-character hash validation

## 🛡️ Admin Functions (Owner Only)

### Set Platform Fee
```clarity
(contract-call? .traffic-data set-platform-fee u3)  ;; Set to 3%
```

### Set Minimum Price
```clarity
(contract-call? .traffic-data set-min-price u2000000)  ;; 2 STX minimum
```

### Set Maximum Duration
```clarity
(contract-call? .traffic-data set-max-duration u100000)  ;; ~695 days
```

## 📊 Data Structures

### Dataset
```clarity
{
  provider: principal,
  title: (string-ascii 100),
  description: (string-ascii 500),
  price: uint,
  location: (string-ascii 50),
  data-hash: (string-ascii 64),
  timestamp: uint,
  active: bool,
  total-sales: uint
}
```

### Access Record
```clarity
{
  purchased-at: uint,
  access-duration: uint,
  expires-at: uint,
  price-paid: uint
}
```

## 💡 Use Cases

1. **Smart City Traffic Management** - Municipal data sharing
2. **Navigation Apps** - Real-time traffic data acquisition
3. **Urban Planning** - Historical traffic pattern analysis
4. **Logistics Companies** - Route optimization data
5. **Research Institutions** - Academic traffic studies

## 🚀 Deployment

1. Deploy contract to Stacks blockchain
2. Contract owner is set to deployer address
3. Platform fee defaults to 5%
4. Minimum price set to 1 STX
5. Ready for dataset registration

