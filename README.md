# Clinical Trial Participant Registry Smart Contract

A comprehensive Clarity smart contract for managing clinical trial participants on the Stacks blockchain. This contract provides a secure, transparent, and immutable system for tracking clinical trial enrollment, participant data, and trial management.

## Overview

This smart contract enables healthcare organizations and research institutions to:
- Create and manage clinical trials
- Register and track participant enrollment
- Maintain consent and medical record hashes for privacy
- Manage multi-investigator authorization
- Track participant status throughout trial lifecycle

## Features

### 🔬 Trial Management
- **Create Trials**: Define trial parameters including name, description, duration, and participant limits
- **Status Control**: Manage trial states (Active, Paused, Completed, Cancelled)
- **Investigator Authorization**: Principal investigators can authorize additional investigators
- **Capacity Management**: Automatic tracking of current vs. maximum participants

### 👥 Participant Management
- **Registration**: Participants self-register with age verification and consent documentation
- **Privacy-First Design**: Medical records and consent stored as hashes (off-chain data protection)
- **Enrollment Tracking**: Complete audit trail of enrollment status changes
- **Data Updates**: Participants can update their consent and medical record hashes

### 🔐 Security & Authorization
- **Role-Based Access**: Contract owner, principal investigators, and authorized investigators
- **Comprehensive Error Handling**: 10 distinct error codes for precise feedback
- **Data Validation**: Input validation on all public functions
- **Participant Privacy**: Only hashes stored on-chain, not sensitive data

## Data Structures

### Trials
```clarity
{
  trial-id: uint,
  name: string-ascii 100,
  description: string-ascii 500,
  principal-investigator: principal,
  start-block: uint,
  end-block: uint,
  status: uint,
  max-participants: uint,
  current-participants: uint,
  created-at: uint
}
```

### Participants
```clarity
{
  participant-id: uint,
  wallet: principal,
  age: uint,
  enrollment-date: uint,
  consent-hash: string-ascii 64,
  medical-record-hash: string-ascii 64,
  is-active: bool
}
```

### Enrollments
```clarity
{
  trial-id: uint,
  participant-id: uint,
  enrollment-status: uint,
  enrolled-at: uint,
  updated-at: uint,
  notes-hash: string-ascii 64
}
```

## Status Codes

### Trial Status
- `1` - Active
- `2` - Paused
- `3` - Completed
- `4` - Cancelled

### Enrollment Status
- `1` - Enrolled
- `2` - Withdrawn
- `3` - Completed
- `4` - Screened-out

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | err-owner-only | Action requires contract owner |
| 101 | err-not-found | Resource not found |
| 102 | err-already-exists | Resource already exists |
| 103 | err-unauthorized | Caller lacks permission |
| 104 | err-invalid-status | Invalid status value |
| 105 | err-trial-not-active | Trial is not active |
| 106 | err-already-enrolled | Participant already enrolled |
| 107 | err-not-enrolled | Participant not enrolled |
| 108 | err-invalid-data | Invalid input data |

## Key Functions

### Public Functions

#### Trial Management
- `create-trial` - Create a new clinical trial
- `update-trial-status` - Change trial status (requires authorization)
- `add-investigator` - Add authorized investigator to trial

#### Participant Management
- `register-participant` - Self-register as a participant
- `enroll-participant` - Enroll participant in a trial (investigators only)
- `update-enrollment-status` - Update participant status in trial
- `update-participant-data` - Update consent/medical record hashes
- `deactivate-participant` - Deactivate participant account

### Read-Only Functions
- `get-trial` - Retrieve trial information
- `get-participant` - Retrieve participant information
- `get-enrollment` - Get enrollment details
- `is-participant-enrolled` - Check if participant is enrolled in trial
- `get-participant-by-wallet` - Look up participant by wallet address
- `get-trial-counter` - Get total number of trials
- `get-participant-counter` - Get total number of participants

## Usage Examples

### Creating a Trial
```clarity
(contract-call? .clinical-trial-registry create-trial
  "Phase II Cancer Study"
  "Evaluating efficacy of new treatment protocol"
  u1000   ;; start-block
  u10000  ;; end-block
  u50)    ;; max-participants
```

### Registering as Participant
```clarity
(contract-call? .clinical-trial-registry register-participant
  u35     ;; age
  "abc123..." ;; consent-hash (SHA-256)
  "def456...") ;; medical-record-hash (SHA-256)
```

### Enrolling a Participant
```clarity
(contract-call? .clinical-trial-registry enroll-participant
  u1    ;; trial-id
  u42)  ;; participant-id
```

## Security Considerations

1. **Off-Chain Data**: Store sensitive medical data off-chain, only store cryptographic hashes
2. **Consent Management**: Hash storage enables verification without exposing consent documents
3. **Authorization Layers**: Multi-tier access control prevents unauthorized modifications
4. **Immutability**: All enrollment history permanently recorded on blockchain
5. **Privacy**: Participant identities protected by wallet addresses

## Best Practices

1. **Hash Generation**: Use SHA-256 for consent and medical record hashes
2. **Off-Chain Storage**: Use IPFS or secure databases for actual documents
3. **Regular Audits**: Monitor trial enrollments and status changes
4. **Investigator Management**: Regularly review authorized investigators
5. **Participant Consent**: Always obtain and verify consent before enrollment

## Technical Specifications

- **Language**: Clarity
- **Blockchain**: Stacks
- **Lines of Code**: 287
- **Data Maps**: 7
- **Public Functions**: 9
- **Read-Only Functions**: 7
- **Error Codes**: 9

## Integration

This contract can be integrated with:
- Healthcare management systems
- Research institution databases
- Patient portals
- Regulatory compliance tools
- Data analytics platforms
