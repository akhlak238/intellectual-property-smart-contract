# Intellectual Property Management Smart Contract

## Overview
The Intellectual Property Management Smart Contract is a decentralized system that allows users to register, verify, and transfer ownership of intellectual properties such as Patents, Copyrights, Trademarks, and Trade Secrets.
The system ensures:
- Ownership transparency
- Immutable verification history
- Secure transfer of IP rights
- Role-based access control
- This project demonstrates advanced smart contract architecture using a Storage + Business Logic separation pattern.
- ## Architecture
-This project follows a modular contract design:
- PropertyStorage.sol` → Stores all state and data
- IntellectualProperty.sol` → Handles business logic

### Key Design Principles:
- Separation of concerns
- Restricted storage access via `onlyBusinessLogic` modifier
- Role-based authorization (Admin, Verifier, User)
- Event-driven architecture
- Immutable owner and controlled initialization
## Features
### User Registration
- Only Admin can register users
- Registered users can create IP
  ### Intellectual Property Creation
- Ensures unique content hash
- Validates registration and expiration dates
- Emits `PropertyAdded` event
### Role-Based Access Control
- Admin management
- Verifier management
- Access restricted using modifiers
### Property Verification
- Only verifiers can verify
- Status transitions: Pending → Verified / Rejected
- Prevents re-verification

### Ownership Transfer
- Only verified and non-expired properties can be transferred
- Maintains complete ownership history
- Prevents transfer to unregistered users

### Security Checks
- Zero address validation
- Duplicate content prevention
- Modifier-based protection
- Controlled business logic access
  
## Security Considerations

- Strict access modifiers
- Storage isolation pattern
- Prevents duplicate IP via content hash mapping
## Test Coverage
Built using:
- Hardhat
- Ethers.js
- Chai

## Tech Stack
- Solidity ^0.8.x
- Hardhat
- Ethers.js
- Chai

## How to Run
npm install
npx hardhat compile
npx hardhat test
