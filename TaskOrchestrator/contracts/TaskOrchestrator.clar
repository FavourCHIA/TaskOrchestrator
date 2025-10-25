;; TaskOrchestrator - Project Task Management Smart Contract
;; A decentralized workflow coordination system secured by Bitcoin through Stacks

;; Constants
(define-constant contract-deployer tx-sender)
(define-constant err-deployer-only (err u100))
(define-constant err-task-not-found (err u101))
(define-constant err-access-denied (err u102))
(define-constant err-task-exists (err u103))
(define-constant err-invalid-state (err u104))

;; Data Variables
(define-data-var task-counter uint u0)

;; Task State Options
(define-constant STATE-PENDING u0)
(define-constant STATE-ACTIVE u1)
(define-constant STATE-REVIEW u2)
(define-constant STATE-COMPLETE u3)

;; Data Maps
(define-map tasks
    { task-id: uint }
    {
        description: (string-ascii 100),
        creator: principal,
        current-assignee: principal,
        state: uint,
        initiated-at: uint,
        modified-at: uint,
        project-name: (string-ascii 100),
        milestone: (string-ascii 100)
    }
)

(define-map task-history
    { task-id: uint, history-id: uint }
    {
        actor: principal,
        state: uint,
        context: (string-ascii 100),
        recorded-at: uint,
        message: (string-ascii 256)
    }
)

(define-map history-counter
    { task-id: uint }
    { total-entries: uint }
)

(define-map verified-collaborators
    { collaborator: principal, creator: principal }
    { verified: bool }
)

;; Read-only functions
(define-read-only (get-task (task-id uint))
    (map-get? tasks { task-id: task-id })
)

(define-read-only (get-history (task-id uint) (history-id uint))
    (map-get? task-history { task-id: task-id, history-id: history-id })
)

(define-read-only (get-history-count (task-id uint))
    (default-to { total-entries: u0 } (map-get? history-counter { task-id: task-id }))
)

(define-read-only (is-collaborator-verified (collaborator principal) (creator principal))
    (default-to false (get verified (map-get? verified-collaborators { collaborator: collaborator, creator: creator })))
)

;; Private functions
(define-private (record-history (task-id uint))
    (let
        (
            (current-total (get total-entries (get-history-count task-id)))
            (new-total (+ current-total u1))
        )
        (map-set history-counter
            { task-id: task-id }
            { total-entries: new-total }
        )
        new-total
    )
)

;; Public functions
(define-public (create-task (description (string-ascii 100)) (project-name (string-ascii 100)) (milestone (string-ascii 100)))
    (let
        (
            (task-id (var-get task-counter))
            (current-height stacks-block-height)
        )
        ;; Create task entry
        (map-set tasks
            { task-id: task-id }
            {
                description: description,
                creator: tx-sender,
                current-assignee: tx-sender,
                state: STATE-PENDING,
                initiated-at: current-height,
                modified-at: current-height,
                project-name: project-name,
                milestone: milestone
            }
        )
        ;; Initialize history counter
        (map-set history-counter
            { task-id: task-id }
            { total-entries: u0 }
        )
        ;; Log initial history
        (map-set task-history
            { task-id: task-id, history-id: u0 }
            {
                actor: tx-sender,
                state: STATE-PENDING,
                context: project-name,
                recorded-at: current-height,
                message: "Task created and awaiting assignment"
            }
        )
        ;; Increment history counter
        (record-history task-id)
        ;; Increment task counter
        (var-set task-counter (+ task-id u1))
        (ok task-id)
    )
)

(define-public (update-task-state (task-id uint) (new-state uint) (context (string-ascii 100)) (message (string-ascii 256)))
    (let
        (
            (task-data (unwrap! (get-task task-id) err-task-not-found))
            (next-history (get total-entries (get-history-count task-id)))
            (current-height stacks-block-height)
        )
        ;; Check if caller is current assignee or verified collaborator
        (asserts! (or 
            (is-eq tx-sender (get current-assignee task-data))
            (is-collaborator-verified tx-sender (get creator task-data))
        ) err-access-denied)
        
        ;; Validate state
        (asserts! (<= new-state STATE-COMPLETE) err-invalid-state)
        
        ;; Update task
        (map-set tasks
            { task-id: task-id }
            (merge task-data {
                state: new-state,
                modified-at: current-height
            })
        )
        
        ;; Add history log entry
        (map-set task-history
            { task-id: task-id, history-id: next-history }
            {
                actor: tx-sender,
                state: new-state,
                context: context,
                recorded-at: current-height,
                message: message
            }
        )
        
        ;; Record history
        (record-history task-id)
        (ok true)
    )
)

(define-public (reassign-task (task-id uint) (new-assignee principal) (context (string-ascii 100)) (message (string-ascii 256)))
    (let
        (
            (task-data (unwrap! (get-task task-id) err-task-not-found))
            (next-history (get total-entries (get-history-count task-id)))
            (current-height stacks-block-height)
        )
        ;; Check if caller is current assignee or verified collaborator
        (asserts! (or 
            (is-eq tx-sender (get current-assignee task-data))
            (is-collaborator-verified tx-sender (get creator task-data))
        ) err-access-denied)
        
        ;; Update task assignee
        (map-set tasks
            { task-id: task-id }
            (merge task-data {
                current-assignee: new-assignee,
                modified-at: current-height,
                state: STATE-REVIEW
            })
        )
        
        ;; Add history log entry
        (map-set task-history
            { task-id: task-id, history-id: next-history }
            {
                actor: new-assignee,
                state: STATE-REVIEW,
                context: context,
                recorded-at: current-height,
                message: message
            }
        )
        
        ;; Record history
        (record-history task-id)
        (ok true)
    )
)

(define-public (verify-collaborator (collaborator principal))
    (begin
        (map-set verified-collaborators
            { collaborator: collaborator, creator: tx-sender }
            { verified: true }
        )
        (ok true)
    )
)

(define-public (remove-collaborator (collaborator principal))
    (begin
        (map-set verified-collaborators
            { collaborator: collaborator, creator: tx-sender }
            { verified: false }
        )
        (ok true)
    )
)