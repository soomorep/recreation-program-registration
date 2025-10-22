# Recreation Program Registration System

A blockchain-based recreation program registration system for parks and recreation departments managing program enrollment and facility bookings.

## Overview

This smart contract system enables transparent and efficient management of recreation programs and facility bookings. Parks departments can automate registration processes, manage enrollments, and track facility usage through an immutable blockchain infrastructure.

## Real-World Application

Parks departments offer diverse recreation programs and facility rentals to communities. This system automates registration and booking management, providing real-time availability, fair enrollment processes, and comprehensive activity tracking.

## Key Features

- **Program Management**: Create and manage recreation programs with capacity and scheduling
- **Registration Processing**: Handle participant enrollments with waitlist management
- **Facility Booking**: Reserve facilities with availability tracking and conflict prevention
- **Capacity Management**: Track enrollment limits and available spaces
- **Waitlist System**: Manage program waitlists when capacity is reached
- **Participant Tracking**: Maintain complete enrollment history per participant
- **Payment Recording**: Track registration fees and payments
- **Authority Controls**: Secure administrative functions for recreation staff

## Smart Contract: recreation-registrar

The `recreation-registrar` contract manages recreation program registration with facility booking and enrollment tracking.

### Core Functions

- Program creation and management
- Registration processing
- Facility booking and scheduling
- Waitlist management
- Participant tracking
- Payment recording
- Authority management

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Tool**: Clarinet

## Getting Started

### Prerequisites

- Clarinet installed
- Stacks wallet

### Installation

```bash
# Clone the repository
git clone https://github.com/soomorep/recreation-program-registration.git

# Navigate to project directory
cd recreation-program-registration

# Run contract checks
clarinet check

# Run tests
clarinet test
```

## Usage

### For Recreation Departments

1. Register as authorized staff
2. Create recreation programs
3. Set capacity and schedules
4. Manage facility bookings
5. Process registrations
6. Handle waitlists
7. Track participation

### For Participants

1. Browse available programs
2. Register for programs
3. Book facilities
4. View registration status
5. Track enrollment history

## Contract Architecture

The contract maintains several key data structures:

- **Programs**: Recreation program definitions with capacity and schedules
- **Registrations**: Participant enrollment records
- **Facilities**: Facility information and booking availability
- **Waitlists**: Waitlist management for full programs
- **Participants**: Participant enrollment history
- **Payments**: Fee and payment tracking

## Security

- Authority-based access control
- Input validation on all parameters
- Capacity enforcement
- Double-booking prevention
- Immutable audit trail

## Contributing

Contributions are welcome! Please follow standard development practices and ensure all tests pass before submitting pull requests.

## License

MIT License

## Contact

For questions or support, please open an issue on GitHub.
