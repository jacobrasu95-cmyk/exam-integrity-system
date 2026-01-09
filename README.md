A blockchain-based solution for securing academic assessment records through immutable storage of student submissions and grading data.

## Overview

This system leverages the Stacks blockchain to create permanent, tamper-proof records of examination submissions and evaluation results. Educational institutions can maintain transparent, verifiable academic records while ensuring data integrity throughout the assessment lifecycle.

## Core Features

### Submission Management
- Register student exam submissions with cryptographic hashes
- Track submission timestamps automatically
- Link submissions to specific courses and exam identifiers
- Store metadata including file hashes and submission details

### Grade Recording
- Record final grades with instructor verification
- Maintain audit trails for grade modifications
- Store grading criteria and rubric information
- Link grades directly to original submissions

### Verification & Auditing
- Query submission history by student or exam
- Verify document authenticity using hash matching
- Generate proof of submission and grading timelines
- Access complete audit trails for compliance

### Access Control
- Role-based permissions for instructors and administrators
- Student access to their own records
- Institution-level management controls
- Secure verification without exposing sensitive data

## Technical Architecture

### Data Structures
- **Submissions**: Maps linking submission IDs to detailed records
- **Grades**: Permanent grade records tied to submissions
- **Instructors**: Authorized educator registry
- **Verification Logs**: Complete audit trail storage

### Security Features
- Principal-based authentication
- Immutable record storage
- Hash-based content verification
- Time-stamped entries for all transactions

## Usage

### For Institutions
1. Register authorized instructors
2. Configure course and exam identifiers
3. Monitor submission and grading activities

### For Instructors
1. Submit student exam records with hashes
2. Record grades with evaluation criteria
3. Update grades when necessary (with full audit trail)

### For Students
1. Verify submission receipt
2. Access grade records
3. Validate document authenticity

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation
```bash
git clone <repository-url>
cd exam-integrity-system
clarinet check
```

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## Contract Functions

### Public Functions
- `submit-exam`: Record new exam submission
- `record-grade`: Store final grade for submission
- `update-grade`: Modify existing grade (with audit)
- `register-instructor`: Add authorized educator
- `revoke-instructor`: Remove instructor access

### Read-Only Functions
- `get-submission`: Retrieve submission details
- `get-grade`: Fetch grade information
- `verify-submission-hash`: Validate document authenticity
- `get-student-submissions`: List all submissions for a student
- `is-instructor`: Check instructor authorization
- `get-submission-count`: Total submissions in system

## Data Privacy

While blockchain data is transparent, this system stores only:
- Cryptographic hashes (not actual exam content)
- Grade values (not detailed evaluations)
- Metadata (timestamps, identifiers)
- Verification information

Sensitive exam content remains off-chain in secure institutional systems.

## License

MIT License

## Support

For questions or issues, please contact your institution's IT department or open an issue in the repository.
