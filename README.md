# Farm Equipment Cooperative Platform

A blockchain-based agricultural sharing economy platform built on Stacks. Enables farmers to jointly own and schedule expensive farming equipment, coordinate maintenance, allocate costs, and track utilization.

## Overview

The Farm Equipment Cooperative Platform democratizes access to expensive agricultural machinery through blockchain-based co-ownership and scheduling. Farmers pool resources to own equipment collectively while managing usage rights transparently.

## Features

### Equipment Co-Ownership
- Register shared farm equipment
- Track ownership shares per farmer
- Calculate investment contributions
- Manage equity distribution

### Usage Scheduling
- Reserve equipment time slots
- Prevent scheduling conflicts
- Track equipment availability
- Fair allocation algorithms

### Maintenance Coordination
- Schedule preventive maintenance
- Track repair history
- Log maintenance costs
- Share maintenance responsibilities

### Cost Allocation
- Divide operational costs among owners
- Track usage-based expenses
- Fuel and supplies management
- Fair cost distribution based on usage

### Utilization Tracking
- Monitor equipment usage hours
- Calculate return on investment
- Generate utilization reports
- Optimize equipment deployment

## Getting Started

```bash
git clone https://github.com/es9797910/Farm-equipment-cooperative.git
cd Farm-equipment-cooperative
npm install
clarinet check
```

## Usage Examples

### Register Equipment
```clarity
(contract-call? .equipment-cooperative-manager register-equipment
    "John Deere 8R 410"
    u5)  ;; number of shares
```

### Purchase Share
```clarity
(contract-call? .equipment-cooperative-manager purchase-share
    u1       ;; equipment-id
    u1)      ;; number of shares
```

### Schedule Usage
```clarity
(contract-call? .equipment-cooperative-manager schedule-usage
    u1       ;; equipment-id
    u1000    ;; start-time
    u8)      ;; duration-hours
```

## Security Features

- Ownership verification
- Scheduling conflict prevention
- Fair usage enforcement
- Transparent cost allocation

## License

MIT License

## Acknowledgments

Built with Clarity on Stacks for agricultural community empowerment.
