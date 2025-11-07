# Evapotranspiration-Driven-Irrigation

ET-based irrigation recommendations with automatic valve control policies.

## Overview

The Evapotranspiration-Driven-Irrigation system is a blockchain-based solution that provides intelligent irrigation management by combining evapotranspiration (ET) data with automated valve control policies. This decentralized approach ensures transparent, tamper-proof irrigation decisions based on real-world environmental data.

## System Architecture

The system consists of two primary smart contracts working in tandem:

### 1. ET Oracle (`et-oracle.clar`)
The ET Oracle contract serves as the data source for daily evapotranspiration estimates. It aggregates and stores ET measurements derived from weather station data and satellite imagery, providing a reliable source of truth for irrigation decisions.

**Key Features:**
- Daily ET data ingestion and storage
- Multi-source data fusion (weather stations and satellite)
- Historical data tracking for trend analysis
- Data validation and quality controls
- Authorized oracle operator management

### 2. Policy Vault (`policy-vault.clar`)
The Policy Vault contract manages automated irrigation policies and valve control authorizations. It defines the rules and conditions under which irrigation valves can be activated based on ET thresholds and other environmental factors.

**Key Features:**
- On-chain policy definition and storage
- Automated valve action authorization
- Multi-level threshold management
- Policy versioning and updates
- Access control for policy administrators
- Audit trail for all valve actions

## How It Works

1. **Data Collection**: Weather and satellite data are processed off-chain to calculate daily ET estimates
2. **Data Upload**: Authorized oracles submit ET data to the `et-oracle` contract
3. **Policy Evaluation**: The `policy-vault` contract evaluates current ET data against defined policies
4. **Valve Authorization**: When policy conditions are met, valve actions are automatically authorized
5. **Execution**: Authorized valve controllers can execute irrigation based on approved policies
6. **Audit**: All actions are recorded on-chain for complete transparency

## Use Cases

- **Agricultural Irrigation**: Optimize water usage for crop production
- **Landscape Management**: Maintain parks and recreational areas efficiently
- **Water Conservation**: Reduce water waste through data-driven decisions
- **Compliance Tracking**: Provide transparent records for regulatory requirements
- **Multi-Stakeholder Coordination**: Enable shared irrigation infrastructure management

## Smart Contract Features

### ET Oracle
- Store daily ET measurements with timestamps
- Support multiple data sources
- Query historical ET data
- Validate data integrity
- Manage oracle operator permissions

### Policy Vault
- Define irrigation thresholds and rules
- Authorize valve actions based on ET data
- Track policy execution history
- Update policies with governance controls
- Emergency override capabilities

## Benefits

- **Water Efficiency**: Irrigate only when needed based on actual ET data
- **Cost Savings**: Reduce water and energy costs through optimization
- **Transparency**: All decisions and data are recorded on-chain
- **Automation**: Minimize manual intervention in irrigation management
- **Scalability**: Support multiple zones and valve configurations
- **Reliability**: Decentralized architecture ensures system availability

## Technical Stack

- **Blockchain**: Stacks blockchain using Clarity smart contracts
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Data Sources**: Weather APIs, satellite imagery services
- **Testing**: Clarinet testing framework with TypeScript

## Getting Started

### Prerequisites
- Clarinet installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone https://github.com/kxjrjdv-blip/Evapotranspiration-Driven-Irrigation.git

# Navigate to project directory
cd Evapotranspiration-Driven-Irrigation

# Install dependencies
npm install

# Check contracts
clarinet check

# Run tests
npm test
```

### Contract Deployment

```bash
# Test on local devnet
clarinet console

# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Contract Interaction

### Submitting ET Data
```clarity
(contract-call? .et-oracle submit-et-data u20250115 u450)
```

### Creating a Policy
```clarity
(contract-call? .policy-vault create-policy "zone-1" u400 u600)
```

### Checking Valve Authorization
```clarity
(contract-call? .policy-vault check-authorization "zone-1")
```

## Security Considerations

- Only authorized oracles can submit ET data
- Policy updates require administrator permissions
- Emergency shutdown mechanisms in place
- All critical operations emit events for monitoring
- Comprehensive input validation on all functions

## Roadmap

- [ ] Multi-zone support with independent policies
- [ ] Integration with IoT valve controllers
- [ ] Advanced policy features (weather forecasts, soil moisture)
- [ ] Mobile app for monitoring and manual overrides
- [ ] DAO governance for policy management
- [ ] Integration with water billing systems

## Contributing

We welcome contributions! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Write tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## License

MIT License - see LICENSE file for details

## Support

For questions, issues, or feature requests, please open an issue on GitHub.

## Acknowledgments

- Stacks Foundation for the Clarity language and tools
- Weather data providers and satellite imagery services
- Agricultural research community for ET calculation methodologies

---

**Note**: This is a demonstration project for blockchain-based irrigation management. Ensure proper testing and validation before deploying in production environments.
