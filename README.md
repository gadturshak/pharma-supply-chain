# Pharmaceutical Supply Chain Tracking System

A blockchain-based solution for tracking pharmaceutical products throughout the supply chain using Clarity smart contracts on the Stacks blockchain.

## Overview

This project implements a comprehensive pharmaceutical supply chain tracking system that ensures transparency, authenticity, and traceability of pharmaceutical products from manufacturer to end consumer. The system addresses critical issues in pharmaceutical distribution including counterfeit drugs, supply chain visibility, and regulatory compliance.

## Features

### Core Functionality
- **Product Registration**: Manufacturers can register new pharmaceutical products with detailed specifications
- **Batch Tracking**: Track individual batches with production details, expiry dates, and quality metrics
- **Supply Chain Events**: Record all movements and transactions throughout the supply chain
- **Authentication Verification**: Verify product authenticity at any point in the supply chain
- **Stakeholder Management**: Manage different types of participants (manufacturers, distributors, pharmacies, regulators)

### Smart Contracts
The system consists of two main smart contracts:

1. **Product Registry Contract** (`product-registry.clar`)
   - Product registration and management
   - Batch creation and tracking
   - Quality assurance records
   - Regulatory compliance tracking

2. **Supply Chain Tracker Contract** (`supply-chain-tracker.clar`)
   - Stakeholder registration and role management
   - Transfer and movement tracking
   - Event logging and audit trails
   - Access control and permissions

## Architecture

The system uses a dual-contract architecture:
- **Product Registry**: Handles product definitions, batch management, and quality records
- **Supply Chain Tracker**: Manages the movement of products between stakeholders

## Key Benefits

- **Transparency**: Complete visibility into product journey from manufacture to consumption
- **Anti-Counterfeiting**: Cryptographic verification prevents fake products from entering the supply chain
- **Regulatory Compliance**: Automated compliance checking and audit trail generation
- **Quality Assurance**: Real-time quality monitoring and alerts for temperature-sensitive products
- **Rapid Response**: Quick identification and isolation of problematic batches during recalls

## Technology Stack

- **Blockchain**: Stacks blockchain
- **Smart Contracts**: Clarity language
- **Development**: Clarinet framework
- **Testing**: Vitest framework

## Getting Started

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet) installed
- Node.js and npm
- Git

### Installation
1. Clone the repository
2. Install dependencies: `npm install`
3. Check contracts: `clarinet check`
4. Run tests: `npm test`

## Contract Functions

### Product Registry
- `register-product`: Register new pharmaceutical products
- `create-batch`: Create new production batches
- `update-quality-status`: Update quality metrics
- `get-product-info`: Retrieve product information
- `get-batch-details`: Get batch-specific data

### Supply Chain Tracker
- `register-stakeholder`: Register supply chain participants
- `transfer-batch`: Record batch transfers between stakeholders
- `log-event`: Record supply chain events
- `verify-chain`: Verify complete supply chain history
- `get-current-holder`: Get current batch holder

## Use Cases

1. **Manufacturing**: Register products and create batches with quality certifications
2. **Distribution**: Track product movements through distribution networks
3. **Retail**: Verify product authenticity before sale
4. **Regulation**: Monitor compliance and conduct audits
5. **Recall Management**: Quickly trace and isolate affected products

## Security Features

- Role-based access control
- Cryptographic batch verification
- Immutable audit trails
- Stakeholder authentication
- Tamper-proof records

## Compliance

The system is designed to support compliance with:
- FDA regulations
- Good Distribution Practice (GDP)
- Track and trace requirements
- Serialization standards

## Future Enhancements

- IoT integration for real-time monitoring
- Machine learning for predictive analytics
- Mobile applications for stakeholders
- Integration with existing ERP systems

## License

This project is licensed under the MIT License.

## Contributing

Please read our contributing guidelines before submitting pull requests.

## Support

For questions and support, please open an issue in the GitHub repository.