# WorkBridge 🌉💼

A decentralized work marketplace built on the Stacks blockchain, enabling trustless connections between employers and contractors with Bitcoin-backed escrow payments.

## Overview

WorkBridge revolutionizes professional services by removing intermediaries through blockchain automation. Employers create listings with escrowed budgets, contractors apply with competitive proposals, and payments are automatically released upon completion—all secured by Bitcoin's immutability.

## Features

### For Employers
- **Create Listings** - Post job opportunities with detailed requirements and budgets
- **Secure Escrow** - Funds automatically locked in smart contract upon listing creation
- **Review Applications** - Evaluate contractor proposals and bid amounts
- **Hire Contractors** - Select the best candidate for your needs
- **Release Payment** - Mark work complete and trigger automatic payment
- **Close & Refund** - Cancel open listings and receive immediate refund

### For Contractors
- **Create Record** - Establish your on-chain professional identity
- **Browse Listings** - Discover job opportunities
- **Apply to Listings** - Submit proposals with custom bid amounts
- **Earn STX** - Receive payments directly in STX tokens
- **Build Reputation** - Track fulfilled contracts and cumulative earnings on-chain

### Platform Features
- **Trustless Escrow** - Smart contract custody eliminates payment risk
- **Transparent Fees** - 2.5% protocol fee (adjustable by owner)
- **On-Chain Analytics** - Track contracts fulfilled, earnings, and ratings
- **Bitcoin Security** - Immutable transaction records anchored to Bitcoin
- **Permissionless** - No gatekeepers or centralized control

## Smart Contract Functions

### Contractor Management
- `create-contractor-record` - Register profile with name and description
- `get-contractor-record` - Query contractor information

### Listing Lifecycle
- `create-listing` - Post new listing with escrow
- `get-listing` - Retrieve listing details
- `close-listing` - Cancel listing and refund escrow (hiring listings only)
- `release-payment` - Complete work and disburse payment

### Application System
- `apply-to-listing` - Submit application with proposal and bid
- `get-application` - Retrieve application details
- `has-applied` - Check if contractor has applied
- `hire-contractor` - Select winning contractor (employers only)

### Platform Operations
- `get-protocol-fee` - View current protocol fee
- `update-protocol-fee` - Adjust protocol fee (owner only)

## Listing Workflow

1. **Employer creates listing** → STX locked in escrow
2. **Contractors apply** → Proposals with custom bid amounts
3. **Employer hires contractor** → Listing state changes to "Contracted"
4. **Work is delivered** → Employer releases payment
5. **Funds disbursed** → Contractor receives payment minus 2.5% fee
6. **Record updated** → Contractor's stats updated on-chain

## Listing States

- `STATE-HIRING (1)` - Accepting contractor applications
- `STATE-CONTRACTED (2)` - Contractor hired, work in progress
- `STATE-PAID (3)` - Work completed, payment released
- `STATE-CLOSED (4)` - Listing cancelled by employer

## Usage Examples

### Creating a Contractor Record

```clarity
(contract-call? .workbridge create-contractor-record "jane-dev" u"Senior Clarity developer with DeFi experience")
```

### Creating a Listing

```clarity
;; Create listing with 1500 STX budget, deadline at block 125000
(contract-call? .workbridge create-listing 
  "DeFi Protocol Audit" 
  u"Need comprehensive security audit of lending protocol"
  u1500000000 ;; 1500 STX in micro-STX
  u125000)
```

### Applying to a Listing

```clarity
(contract-call? .workbridge apply-to-listing 
  u1 
  u"Certified auditor with 30+ protocol audits completed" 
  u1300000000) ;; Bidding 1300 STX
```

### Releasing Payment

```clarity
;; Employer releases payment to contractor
(contract-call? .workbridge release-payment u1)
```

## Security Considerations

- **Escrow Protection** - Funds locked in contract until work completion
- **Authorization Guards** - Only employers can release payment/close their listings
- **Duplicate Prevention** - Contractors cannot apply multiple times to same listing
- **Fee Limitations** - Protocol fee capped at 10% maximum
- **Immutable Ledger** - All transactions permanently recorded on Bitcoin

## Roadmap

- [ ] Milestone-based payment releases
- [ ] Decentralized dispute resolution
- [ ] Contractor rating and review system
- [ ] Skill verification badges
- [ ] Multi-signature approvals for large contracts
- [ ] NFT-based achievement credentials
- [ ] Native Bitcoin (L1) payment support
- [ ] DAO governance for protocol parameters
