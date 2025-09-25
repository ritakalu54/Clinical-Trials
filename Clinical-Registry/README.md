# Decentralized Clinical Trial Management Smart Contract

## Overview

This smart contract provides a decentralized platform for managing clinical trials on the Stacks blockchain. It enables researchers to create trials, manage participant enrollment, collect data, and process payments transparently and securely.

## Features

- **Trial Creation and Management**: Researchers can create, activate, and complete clinical trials
- **Participant Enrollment**: Secure enrollment system with capacity management
- **Data Collection**: Hash-based data submission with verification capabilities
- **Payment Processing**: Automated compensation for enrollment, visits, and completion
- **Transparency**: All trial activities are recorded on-chain for audit purposes
- **Access Control**: Role-based permissions for researchers and participants

## Contract Architecture

### Core Data Structures

#### Trials Map
Stores comprehensive trial information including:
- Trial metadata (title, description, researcher)
- Status and capacity management
- Payment structure (enrollment, visit, completion rewards)
- Budget tracking and timeline

#### Participants Map
Tracks participant enrollment and activity:
- Enrollment timestamps and status
- Visit tracking and completion metrics
- Payment history and withdrawal information

#### Trial Data Map
Manages data submissions with:
- Hash-based data integrity verification
- Submission timestamps and verification status
- Support for multiple data types (screening, baseline, follow-up, adverse events, completion)

#### Payments Map
Maintains transparent payment records:
- Payment types and amounts
- Processing timestamps
- Transaction tracking for audit trails

### Trial Status Flow

1. **DRAFT** (0) - Initial trial creation
2. **RECRUITING** (1) - Active participant recruitment
3. **ACTIVE** (2) - Trial in progress with data collection
4. **COMPLETED** (3) - Trial successfully finished
5. **CANCELLED** (4) - Trial terminated early

### Data Collection Types

- **SCREENING** (0) - Initial participant screening data
- **BASELINE** (1) - Pre-treatment baseline measurements
- **FOLLOWUP** (2) - Regular follow-up visit data
- **ADVERSE-EVENT** (3) - Adverse event reporting
- **COMPLETION** (4) - Final trial completion data

### Payment Types

- **ENROLLMENT** (0) - Initial enrollment compensation
- **VISIT** (1) - Per-visit payment for data submission
- **COMPLETION** (2) - Final completion bonus
- **EARLY-WITHDRAWAL** (3) - Partial compensation for early withdrawal

## Public Functions

### Trial Management

#### `create-trial`
Creates a new clinical trial with specified parameters.

**Parameters:**
- `title` (string-ascii 256): Trial title
- `description` (string-ascii 1024): Detailed trial description
- `max-participants` (uint): Maximum number of participants
- `enrollment-reward` (uint): Payment for enrollment
- `visit-reward` (uint): Payment per data submission
- `completion-reward` (uint): Bonus for trial completion
- `duration-blocks` (uint): Expected trial duration in blocks
- `total-budget` (uint): Total allocated budget

**Returns:** Trial ID (uint)

#### `activate-trial`
Activates a draft trial to begin recruitment.

**Parameters:**
- `trial-id` (uint): ID of trial to activate

**Authorization:** Trial researcher only

#### `complete-trial`
Marks a trial as completed.

**Parameters:**
- `trial-id` (uint): ID of trial to complete

**Authorization:** Trial researcher only

#### `emergency-cancel-trial`
Emergency cancellation function for contract owner.

**Parameters:**
- `trial-id` (uint): ID of trial to cancel

**Authorization:** Contract owner only

### Participant Functions

#### `enroll-participant`
Enrolls the caller as a participant in the specified trial.

**Parameters:**
- `trial-id` (uint): ID of trial to join

**Requirements:**
- Trial must be in RECRUITING status
- Trial must have available capacity
- Participant must not already be enrolled

#### `submit-data`
Submits clinical data for verification.

**Parameters:**
- `trial-id` (uint): Trial ID
- `data-type` (uint): Type of data being submitted
- `data-hash` (buff 32): Hash of the submitted data

**Returns:** Submission ID (uint)

#### `withdraw-participant`
Allows participant to withdraw from trial.

**Parameters:**
- `trial-id` (uint): Trial ID
- `reason` (optional string-ascii 256): Optional withdrawal reason

### Data Verification

#### `verify-data`
Allows researchers to verify submitted data.

**Parameters:**
- `trial-id` (uint): Trial ID
- `participant` (principal): Participant address
- `data-type` (uint): Type of data to verify
- `submission-id` (uint): Submission ID to verify

**Authorization:** Trial researcher only

## Read-Only Functions

### Trial Information

- `get-trial-info(trial-id)`: Returns complete trial information
- `get-trial-capacity(trial-id)`: Returns current capacity status
- `get-trial-budget(trial-id)`: Returns budget allocation and usage

### Participant Information

- `get-participant-info(trial-id, participant)`: Returns participant enrollment details
- `is-participant-enrolled(trial-id, participant)`: Checks enrollment status

### Data and Payments

- `get-trial-data(trial-id, participant, data-type, submission-id)`: Returns data submission details
- `get-payment-info(trial-id, participant, payment-id)`: Returns payment information

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR-UNAUTHORIZED-ACCESS | Caller lacks required permissions |
| 101 | ERR-TRIAL-NOT-FOUND | Specified trial does not exist |
| 102 | ERR-TRIAL-ALREADY-EXISTS | Trial already exists |
| 103 | ERR-TRIAL-NOT-ACTIVE | Trial is not in active status |
| 104 | ERR-TRIAL-ALREADY-ACTIVE | Trial is already active |
| 105 | ERR-PARTICIPANT-NOT-FOUND | Participant not enrolled |
| 106 | ERR-PARTICIPANT-ALREADY-ENROLLED | Participant already enrolled |
| 107 | ERR-INVALID-TRIAL-STATUS | Invalid trial status for operation |
| 108 | ERR-INSUFFICIENT-FUNDS | Insufficient budget allocation |
| 109 | ERR-PAYMENT-ALREADY-PROCESSED | Payment already processed |
| 110 | ERR-INVALID-DATA-TYPE | Invalid data type specified |
| 111 | ERR-DATA-ALREADY-SUBMITTED | Data already submitted |
| 112 | ERR-INVALID-PAYMENT-AMOUNT | Invalid payment amount |
| 113 | ERR-TRIAL-CAPACITY-EXCEEDED | Trial capacity exceeded |
| 114 | ERR-INVALID-TRIAL-DURATION | Invalid trial duration |
| 115 | ERR-PARTICIPANT-NOT-ELIGIBLE | Participant not eligible |

## Usage Examples

### Creating a Trial

```clarity
(contract-call? .clinical-trial-contract create-trial 
  "COVID-19 Vaccine Efficacy Study"
  "Phase III randomized controlled trial evaluating vaccine efficacy"
  u1000          ;; max participants
  u50            ;; enrollment reward
  u25            ;; visit reward  
  u100           ;; completion reward
  u52560         ;; duration (approximately 1 year in blocks)
  u175000)       ;; total budget
```

### Enrolling as Participant

```clarity
(contract-call? .clinical-trial-contract enroll-participant u1)
```

### Submitting Data

```clarity
(contract-call? .clinical-trial-contract submit-data 
  u1                    ;; trial-id
  u1                    ;; baseline data type
  0x1234567890abcdef)   ;; data hash
```

## Security Considerations

- **Access Control**: Functions are protected with appropriate authorization checks
- **Data Integrity**: All data submissions use cryptographic hashes
- **Budget Management**: Automatic budget validation prevents overspending
- **State Validation**: Comprehensive status checks prevent invalid state transitions
- **Emergency Controls**: Contract owner has emergency cancellation capabilities

## Development and Testing

### Prerequisites

- Stacks blockchain development environment
- Clarity language support
- Testing framework (clarinet recommended)

### Deployment

1. Deploy contract to Stacks testnet/mainnet
2. Verify contract deployment and initialization
3. Test core functionality with sample trials
4. Configure monitoring and alerting systems

## Compliance and Governance

This smart contract is designed to support clinical trial management while maintaining compliance with relevant regulations. However, users should:

- Ensure compliance with local clinical trial regulations
- Implement appropriate off-chain data management systems
- Maintain proper documentation and audit trails
- Follow institutional review board (IRB) requirements
- Implement data privacy and security measures