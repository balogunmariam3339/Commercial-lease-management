# Commercial Lease Management

A blockchain-based property management platform for handling commercial lease agreements, rent escalations, maintenance requests, payment processing, and tenant communications with complete transparency and automation.

## Overview

This platform provides a decentralized solution for managing commercial real estate leases throughout their entire lifecycle. Built on the Stacks blockchain using Clarity smart contracts, it ensures transparent rent calculations, automated escalations, verifiable maintenance tracking, and immutable lease agreement records.

## Features

### 1. Lease Agreement Management
- Create and store lease agreements on-chain
- Track lease terms, durations, and conditions
- Monitor lease status (active, pending, expired, terminated)
- Support for multiple property types and configurations
- Immutable lease history and amendments

### 2. Rent Escalation Calculations
- Automated annual rent increases based on defined schedules
- Support for percentage-based and fixed-amount escalations
- CPI (Consumer Price Index) adjustment tracking
- Calculate escalated rent for any period
- Transparent escalation formulas

### 3. Maintenance Request System
- Submit and track maintenance requests
- Priority-based request management (low, medium, high, urgent)
- Status tracking (submitted, in-progress, completed, cancelled)
- Link requests to specific properties and tenants
- Cost tracking and approval workflows

### 4. Payment Processing
- Record rent payments with timestamp verification
- Track payment history for each lease
- Calculate outstanding balances
- Late payment tracking and penalties
- Payment reconciliation

### 5. Tenant Communication
- Send notifications to tenants
- Track communication history
- Message categorization (general, urgent, maintenance, payment)
- Read receipt tracking
- Multi-tenant broadcast capabilities

## Smart Contract: lease-manager

The `lease-manager` contract manages all core functionality through the following capabilities:

- **Lease Creation**: Register new commercial lease agreements with complete terms
- **Rent Calculation**: Compute current and future rent with escalations
- **Maintenance Tracking**: Submit and manage property maintenance requests
- **Payment Recording**: Document rent payments and track balances
- **Communication**: Send and track messages to tenants
- **Access Control**: Role-based permissions for landlords, property managers, and tenants

## Technical Architecture

### Contract Structure
- Data maps for leases, payments, maintenance requests, and communications
- Counter variables for generating unique identifiers
- Error codes for comprehensive error handling
- Public functions for state-changing operations
- Read-only functions for data queries and calculations

### Data Models
- **Lease**: lease-id, property-id, tenant, landlord, start-date, end-date, base-rent, escalation-rate, status
- **Payment**: payment-id, lease-id, amount, payment-date, period-start, period-end, payment-method
- **Maintenance Request**: request-id, property-id, tenant, description, priority, status, submitted-date, completion-date
- **Communication**: message-id, lease-id, sender, recipient, content, category, sent-date, read-status

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Smart contract development tool
- Node.js and npm (for testing)
- Git

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd Commercial-lease-management
```

2. Install dependencies:
```bash
npm install
```

### Development

1. Check contract syntax:
```bash
clarinet check
```

2. Run tests:
```bash
clarinet test
```

3. Open Clarinet console:
```bash
clarinet console
```

## Usage Examples

### Creating a Lease
```clarity
(contract-call? .lease-manager create-lease 
  u101 
  'SP123...TENANT 
  u1704067200 
  u1735689600 
  u5000 
  u3)
```

### Recording a Payment
```clarity
(contract-call? .lease-manager record-payment 
  u1 
  u5000 
  u1704067200 
  u1706745600 
  "Bank Transfer")
```

### Submitting Maintenance Request
```clarity
(contract-call? .lease-manager submit-maintenance-request 
  u101 
  "HVAC system not working" 
  u3)
```

### Calculating Escalated Rent
```clarity
(contract-call? .lease-manager calculate-escalated-rent 
  u1 
  u2)
```

## Security Considerations

- Only authorized landlords can create leases
- Tenants can only submit requests for their own properties
- Payment recording restricted to landlord or property manager
- All lease terms are immutably recorded
- Transparent rent escalation calculations
- Complete audit trail for all transactions

## Testing

The project includes comprehensive test suites covering:
- Lease creation and validation
- Rent escalation calculations
- Payment recording and balance tracking
- Maintenance request workflows
- Communication delivery
- Authorization and access control
- Error handling and edge cases

Run tests with:
```bash
npm test
```

## Deployment

### Testnet Deployment
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Contributing

Contributions are welcome! Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the MIT License.

## Support

For questions or issues:
- Open an issue on GitHub
- Contact the development team
- Review documentation at [Clarity Documentation](https://docs.stacks.co/clarity)

## Acknowledgments

- Built with Clarity smart contract language
- Powered by Stacks blockchain
- Developed with Clarinet framework

---

**Important**: This system manages legally binding lease agreements. Ensure compliance with local real estate laws and regulations in your jurisdiction.
