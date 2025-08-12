# Blockchain-Based Public Storage Facility and Warehouse Regulation System

## Overview

This system provides a comprehensive blockchain-based solution for regulating public storage facilities and warehouses. It consists of five interconnected smart contracts that manage different aspects of storage facility operations, ensuring compliance, safety, and proper governance.

## System Architecture

### Core Contracts

1. **Storage Facility Licensing Contract** (`storage-facility-licensing.clar`)
    - Issues and manages permits for storage unit rental businesses
    - Tracks facility information, licensing status, and compliance
    - Manages license renewals and revocations

2. **Warehouse Safety Inspection Contract** (`warehouse-safety-inspection.clar`)
    - Conducts and records fire safety inspections
    - Manages structural integrity assessments
    - Tracks inspection schedules and compliance status

3. **Hazardous Material Storage Contract** (`hazardous-material-storage.clar`)
    - Regulates storage of flammable, toxic, and dangerous materials
    - Issues hazmat storage permits
    - Monitors compliance with safety regulations

4. **Access Control Management Contract** (`access-control-management.clar`)
    - Ensures proper security and access controls
    - Manages authorized personnel and access levels
    - Tracks security incidents and responses

5. **Abandoned Property Handling Contract** (`abandoned-property-handling.clar`)
    - Manages auctions of abandoned storage unit contents
    - Handles legal procedures for property abandonment
    - Distributes auction proceeds according to regulations

## Key Features

### Licensing Management
- Automated permit issuance and renewal
- Compliance tracking and reporting
- Fee collection and management
- License status verification

### Safety Compliance
- Scheduled inspection management
- Fire safety certification
- Structural integrity monitoring
- Violation tracking and remediation

### Hazardous Material Oversight
- Material classification and permits
- Storage capacity limits
- Emergency response protocols
- Regulatory compliance monitoring

### Security Management
- Multi-level access control
- Personnel authorization tracking
- Security incident logging
- Audit trail maintenance

### Property Management
- Abandoned property identification
- Auction scheduling and management
- Legal compliance for property disposal
- Revenue distribution

## Data Structures

### Facility Information
- Facility ID and registration details
- Owner and operator information
- Location and capacity data
- License and permit status

### Inspection Records
- Inspection dates and types
- Inspector credentials
- Compliance status and violations
- Remediation requirements and deadlines

### Material Storage Records
- Material types and classifications
- Storage quantities and locations
- Permit requirements and expiration dates
- Safety protocol compliance

### Access Control Records
- Personnel authorization levels
- Access logs and timestamps
- Security incident reports
- System maintenance records

### Property Records
- Unit contents and valuations
- Abandonment timelines
- Auction schedules and results
- Legal documentation

## Security Features

- Role-based access control
- Multi-signature requirements for critical operations
- Immutable audit trails
- Automated compliance checking
- Emergency override capabilities

## Compliance Framework

The system ensures compliance with:
- Local storage facility regulations
- Fire safety codes
- Hazardous material handling requirements
- Property abandonment laws
- Data protection and privacy regulations

## Getting Started

### Prerequisites
- Clarinet development environment
- Node.js and npm
- Vitest for testing

### Installation
1. Clone the repository
2. Install dependencies: `npm install`
3. Run tests: `npm test`
4. Deploy contracts using Clarinet

### Usage
Each contract provides specific functions for different stakeholders:
- **Regulators**: Issue permits, conduct inspections, enforce compliance
- **Facility Operators**: Apply for licenses, report incidents, manage operations
- **Inspectors**: Record inspection results, track violations
- **Auctioneers**: Manage abandoned property auctions
- **Public**: Verify facility compliance and licensing status

## Testing

Comprehensive test suite covers:
- Contract deployment and initialization
- Function execution and error handling
- Data integrity and validation
- Access control and permissions
- Integration scenarios

Run tests with: `npm test`

## Contributing

Please read the PR-DETAILS.md file for contribution guidelines and development standards.

## License

This project is licensed under the MIT License - see the LICENSE file for details.

