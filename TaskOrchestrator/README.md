# TaskOrchestrator Smart Contract

A decentralized project task management system built on Stacks blockchain, secured by Bitcoin's consensus mechanism.

## Overview

TaskOrchestrator provides a transparent, immutable workflow coordination solution that enables teams to manage tasks, track progress, and maintain accountability across distributed projects. Every state change and reassignment is permanently recorded on the blockchain, ensuring complete transparency and trust throughout the project lifecycle.

## Features

- **Task Creation**: Initialize new tasks with descriptions, project associations, and milestone tracking
- **State Management**: Track tasks through multiple workflow stages (Pending, Active, Review, Complete)
- **Task Reassignment**: Seamlessly delegate tasks between team members with full audit trails
- **Collaborator Verification**: Creators can verify trusted collaborators to update their tasks
- **Complete History Log**: Every task maintains a full chronological record of all changes
- **Decentralized Trust**: All data is stored immutably on the Stacks blockchain

## Task State Flow

```
STATE-PENDING (0) → STATE-ACTIVE (1) → STATE-REVIEW (2) → STATE-COMPLETE (3)
```

## Core Functions

### Create Task
```clarity
(create-task (description (string-ascii 100)) 
             (project-name (string-ascii 100)) 
             (milestone (string-ascii 100)))
```
Creates a new task entry and returns the unique task ID.

### Update State
```clarity
(update-task-state (task-id uint) 
                   (new-state uint) 
                   (context (string-ascii 100)) 
                   (message (string-ascii 256)))
```
Updates a task's state. Only the current assignee or verified collaborators can perform this action.

### Reassign Task
```clarity
(reassign-task (task-id uint) 
               (new-assignee principal) 
               (context (string-ascii 100)) 
               (message (string-ascii 256)))
```
Transfers task ownership to a new assignee and automatically sets state to REVIEW.

### Collaborator Management
```clarity
(verify-collaborator (collaborator principal))
(remove-collaborator (collaborator principal))
```
Creators can verify or remove collaborator permissions for updating their tasks.

## Read-Only Functions

- `get-task`: Retrieve complete task information
- `get-history`: Fetch specific history entry details
- `get-history-count`: Get total number of history entries for a task
- `is-collaborator-verified`: Check if a collaborator is verified by a creator

## Data Structure

### Task Record
- `description`: Brief summary of the task
- `creator`: Principal who created the task
- `current-assignee`: Principal currently responsible for the task
- `state`: Current workflow state (0-3)
- `initiated-at`: Block height when task was created
- `modified-at`: Block height of last modification
- `project-name`: Associated project identifier
- `milestone`: Target milestone or sprint

### History Log
- `actor`: Principal who performed the action
- `state`: State at time of entry
- `context`: Contextual information about the change
- `recorded-at`: Block height when entry was created
- `message`: Additional details or notes

## Use Cases

- **Agile Development**: Track sprint tasks and story progress
- **Open Source Projects**: Coordinate distributed contributor work
- **DAO Operations**: Manage decentralized organization tasks
- **Freelance Coordination**: Track deliverables across client projects
- **Compliance Workflows**: Maintain auditable records of task completion

## Error Codes

- `u100`: Deployer-only operation attempted by non-deployer
- `u101`: Task not found
- `u102`: Access denied - unauthorized user
- `u103`: Task already exists
- `u104`: Invalid state code provided

## Security Features

- Permission verification for all state-changing operations
- Verification system for multi-party collaboration
- Immutable audit trail of all task changes
- Blockchain-secured data integrity
