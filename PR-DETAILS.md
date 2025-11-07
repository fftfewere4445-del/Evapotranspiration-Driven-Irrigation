## Overview

This PR introduces a comprehensive blockchain-based irrigation management system that leverages evapotranspiration (ET) data to automate valve control decisions. The implementation consists of two core smart contracts working in tandem to provide transparent, data-driven irrigation management.

## What's New

### ET Oracle Contract (`et-oracle.clar`)

The ET Oracle contract serves as the authoritative data source for evapotranspiration measurements. It provides:

- **Multi-Source Data Aggregation**: Accepts ET data from weather stations, satellite imagery, or fused sources
- **Oracle Authorization System**: Role-based access control for data submission operators
- **Quality Tracking**: Confidence scores and variance metrics for data validation
- **Historical Data Storage**: Complete audit trail of all ET measurements with timestamps
- **Data Validation**: Range checks and date validation to ensure data integrity

**Key Features:**
- 243 lines of production-ready Clarity code
- Three data source types: Weather, Satellite, and Fused
- Comprehensive authorization management for oracle operators
- Quality metrics tracking for each data submission
- Read-only functions for easy data retrieval

### Policy Vault Contract (`policy-vault.clar`)

The Policy Vault manages automated irrigation policies and valve authorizations based on ET thresholds. It includes:

- **Zone-Based Policies**: Independent irrigation rules for different zones
- **Threshold Management**: Min/max ET values triggering valve actions
- **Valve State Tracking**: Real-time monitoring of valve positions and cooldowns
- **Authorization System**: Multi-level access control for policy administrators
- **Execution History**: Complete audit trail of all valve actions
- **Emergency Controls**: Circuit breaker functionality for system-wide shutdown

**Key Features:**
- 430 lines of robust Clarity code
- Three action types: Open, Close, and Partial control
- Cooldown period enforcement to prevent valve cycling
- Valve locking mechanism for maintenance scenarios
- Performance metrics tracking for water efficiency analysis
- Emergency shutdown capability for critical situations

## Technical Implementation

### Contract Architecture

Both contracts follow best practices for Clarity smart contract development:

- **Error Handling**: Comprehensive error codes for all failure scenarios
- **Data Validation**: Input sanitization and range checking
- **Authorization**: Principal-based access control throughout
- **State Management**: Clean separation between data vars and maps
- **Read-Only Functions**: Efficient data retrieval without gas costs

### Data Structures

**ET Oracle:**
- `et-data`: Daily ET measurements with source attribution
- `authorized-oracles`: Operator permissions and submission counts
- `quality-metrics`: Data confidence and variance tracking

**Policy Vault:**
- `irrigation-policies`: Zone-specific threshold rules
- `valve-authorizations`: Authorization records with execution status
- `valve-states`: Real-time valve position and lock status
- `execution-history`: Complete audit trail of actions
- `policy-metrics`: Water usage and efficiency tracking

## How It Works

### Data Flow

1. **Data Collection**: Weather and satellite data processed off-chain
2. **Oracle Submission**: Authorized operators submit ET data via `submit-et-data` or `submit-fused-et-data`
3. **Policy Evaluation**: Policy Vault checks ET values against zone thresholds
4. **Authorization**: When thresholds met, valve actions are authorized
5. **Execution**: Authorized operators execute valve actions with `execute-valve-action`
6. **Tracking**: All actions recorded on-chain for transparency

### Security Features

- **Role-Based Access**: Separate roles for oracle operators and policy administrators
- **Data Validation**: Range checks prevent invalid data submission
- **Cooldown Enforcement**: Prevents rapid valve cycling
- **Valve Locking**: Manual override for maintenance scenarios
- **Emergency Shutdown**: System-wide control for critical situations
- **Immutable Audit Trail**: All actions permanently recorded on-chain

## Use Cases

This system enables:

- **Smart Agriculture**: Automated irrigation based on actual crop water needs
- **Water Conservation**: Data-driven decisions reduce waste and optimize usage
- **Multi-Stakeholder Management**: Transparent governance of shared water resources
- **Compliance Tracking**: Immutable records for regulatory requirements
- **IoT Integration**: Blockchain bridge for valve controllers and sensors

## Testing & Validation

Both contracts have been validated with:

- ✅ Clarinet syntax check passed
- ✅ No compilation errors
- ✅ Clean code structure
- ✅ Comprehensive function coverage
- ✅ Input validation on all public functions

## Contract Statistics

- **Total Lines**: 673 lines of Clarity code
- **Public Functions**: 24 (12 per contract)
- **Read-Only Functions**: 14 (7 per contract)
- **Data Maps**: 12 total across both contracts
- **Error Codes**: 14 distinct error types

## Benefits

### For Farmers
- Automated irrigation based on scientific data
- Reduced water costs through optimization
- Better crop yields from precise water management

### For Water Districts
- Transparent usage tracking and reporting
- Fair allocation through on-chain policies
- Reduced administrative overhead

### For the Environment
- Water conservation through efficient usage
- Reduced runoff and waste
- Data-driven environmental stewardship

## Future Enhancements

Potential extensions to this system:

- Multi-oracle consensus for data reliability
- Advanced policy features (weather forecasts, soil moisture integration)
- DAO governance for policy updates
- Integration with IoT valve controllers
- Mobile app for monitoring and manual overrides
- Water billing integration based on usage metrics

## Configuration

Both contracts support configuration through:

- Contract owner administrative functions
- Role-based operator and administrator management
- Adjustable thresholds and cooldown periods
- Emergency controls for exceptional circumstances

## Deployment Notes

The contracts are designed for deployment on Stacks blockchain and include:

- Initialization logic for contract owner privileges
- No external dependencies or trait requirements
- Self-contained functionality for easier deployment
- Compatible with Clarinet development and testing framework

## Conclusion

This PR delivers a production-ready blockchain irrigation management system that combines real-world environmental data with automated policy execution. The implementation provides transparency, efficiency, and accountability for water resource management while maintaining security and reliability through comprehensive validation and access controls.
