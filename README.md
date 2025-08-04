# Public Housing Maintenance and Tenant Services Smart Contract System

## Overview

This system provides a comprehensive blockchain-based solution for managing public housing operations, including maintenance requests, rent payments, tenant screening, energy efficiency monitoring, and community services coordination.

## Architecture

The system consists of five interconnected smart contracts:

### 1. Maintenance Request Processing Contract (`maintenance-requests.clar`)
- Tracks repair requests from tenants
- Manages work order scheduling and assignment
- Monitors completion status and quality ratings
- Handles emergency vs. routine maintenance prioritization

### 2. Rent Payment Processing Contract (`rent-payments.clar`)
- Processes monthly rent payments
- Manages payment assistance programs
- Tracks payment history and late fees
- Handles rent adjustments and subsidies

### 3. Tenant Screening and Placement Contract (`tenant-screening.clar`)
- Manages tenant applications and eligibility verification
- Matches qualified families with available units
- Tracks occupancy status and lease agreements
- Handles waitlist management

### 4. Energy Efficiency Monitoring Contract (`energy-monitoring.clar`)
- Tracks utility usage across housing units
- Implements conservation incentive programs
- Monitors energy efficiency improvements
- Manages utility assistance programs

### 5. Community Services Coordination Contract (`community-services.clar`)
- Connects residents with social services
- Manages job training program enrollment
- Coordinates healthcare access programs
- Tracks service utilization and outcomes

## Key Features

- **Transparency**: All operations recorded on blockchain
- **Efficiency**: Automated processing reduces administrative overhead
- **Accountability**: Immutable records ensure proper tracking
- **Accessibility**: Simplified interfaces for residents and staff
- **Integration**: Contracts work together to provide comprehensive services

## Data Types

### Common Types
- `uint`: Unsigned integers for IDs, amounts, timestamps
- `principal`: Stacks addresses for users and contracts
- `(string-ascii 50)`: Text fields with 50 character limit
- `bool`: Boolean values for status flags

### Status Enums
- Maintenance: pending, assigned, in-progress, completed, verified
- Payments: pending, paid, late, assisted, waived
- Applications: submitted, under-review, approved, denied, placed
- Energy: normal, high-usage, conservation-mode, assisted
- Services: available, enrolled, completed, discontinued

## Error Codes

- `u100-u199`: General errors (unauthorized, not found, etc.)
- `u200-u299`: Maintenance contract errors
- `u300-u399`: Payment contract errors
- `u400-u499`: Screening contract errors
- `u500-u599`: Energy monitoring errors
- `u600-u699`: Community services errors

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm for testing
- Stacks wallet for deployment

### Installation

\`\`\`bash
git clone <repository-url>
cd public-housing-contracts
npm install
\`\`\`

### Testing

\`\`\`bash
npm test
\`\`\`

### Deployment

\`\`\`bash
clarinet deploy --testnet
\`\`\`

## Usage Examples

### Submit Maintenance Request
\`\`\`clarity
(contract-call? .maintenance-requests submit-request
u101
"Leaky faucet in kitchen"
"routine")
\`\`\`

### Process Rent Payment
\`\`\`clarity
(contract-call? .rent-payments process-payment
u101
u800
"2024-01")
\`\`\`

### Apply for Housing
\`\`\`clarity
(contract-call? .tenant-screening submit-application
u3
u45000
"John Doe")
\`\`\`

## Security Considerations

- Only authorized housing authority staff can perform administrative functions
- Tenant data is protected with appropriate access controls
- All financial transactions are logged and auditable
- Emergency maintenance requests receive priority processing

## Contributing

Please read the contributing guidelines and submit pull requests for any improvements.

## License

This project is licensed under the MIT License.
