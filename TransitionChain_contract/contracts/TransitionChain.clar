;; title: TransitionChain
;; version: 1.0.0
;; summary: Renewable transition governance contract
;; description: Enables community voting on clean power adoption and carbon reduction targets with escrow-locked implementation funding

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-VOTED (err u102))
(define-constant ERR-PROPOSAL-ENDED (err u103))
(define-constant ERR-PROPOSAL-NOT-PASSED (err u104))
(define-constant ERR-INSUFFICIENT-FUNDS (err u105))
(define-constant ERR-FUNDS-ALREADY-RELEASED (err u106))
(define-constant ERR-PROPOSAL-ACTIVE (err u107))
(define-constant ERR-INVALID-PARAMETERS (err u108))

;; Voting parameters
(define-constant VOTING-PERIOD u1440) ;; ~10 days in blocks (assuming 10 min blocks)
(define-constant QUORUM-PERCENTAGE u20) ;; 20% of registered voters
(define-constant PASS-THRESHOLD u51) ;; 51% approval needed

;; data vars
(define-data-var proposal-counter uint u0)
(define-data-var total-registered-voters uint u0)

;; data maps
(define-map Proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        carbon-reduction-target: uint, ;; percentage reduction target
        funding-amount: uint, ;; amount in STX (microSTX)
        start-block: uint,
        end-block: uint,
        yes-votes: uint,
        no-votes: uint,
        executed: bool,
        funds-released: bool
    }
)

(define-map Votes
    { proposal-id: uint, voter: principal }
    { vote: bool } ;; true = yes, false = no
)

(define-map RegisteredVoters
    principal
    { registered: bool, voting-power: uint }
)

(define-map ProposalFunds
    uint
    { escrow-balance: uint }
)

;; public functions

;; Register as a voter with voting power (initially 1 vote per person)
(define-public (register-voter)
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? RegisteredVoters caller)) ERR-ALREADY-VOTED)
        (map-set RegisteredVoters caller { registered: true, voting-power: u1 })
        (var-set total-registered-voters (+ (var-get total-registered-voters) u1))
        (ok true)
    )
)

;; Create a new proposal for renewable transition
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (carbon-reduction-target uint)
    (funding-amount uint))
    (let
        (
            (proposal-id (+ (var-get proposal-counter) u1))
            (caller tx-sender)
        )
        ;; Validate inputs
        (asserts! (> (len title) u0) ERR-INVALID-PARAMETERS)
        (asserts! (> (len description) u0) ERR-INVALID-PARAMETERS)
        (asserts! (and (> carbon-reduction-target u0) (<= carbon-reduction-target u100)) ERR-INVALID-PARAMETERS)
        (asserts! (> funding-amount u0) ERR-INVALID-PARAMETERS)

        ;; Create proposal
        (map-set Proposals proposal-id
            {
                proposer: caller,
                title: title,
                description: description,
                carbon-reduction-target: carbon-reduction-target,
                funding-amount: funding-amount,
                start-block: stacks-block-height,
                end-block: (+ stacks-block-height VOTING-PERIOD),
                yes-votes: u0,
                no-votes: u0,
                executed: false,
                funds-released: false
            }
        )

        ;; Initialize escrow
        (map-set ProposalFunds proposal-id { escrow-balance: u0 })

        ;; Increment counter
        (var-set proposal-counter proposal-id)

        (ok proposal-id)
    )
)

;; Fund a proposal (lock funds in escrow)
(define-public (fund-proposal (proposal-id uint) (amount uint))
    (let
        (
            (proposal (unwrap! (map-get? Proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (current-escrow (unwrap! (map-get? ProposalFunds proposal-id) ERR-PROPOSAL-NOT-FOUND))
        )
        ;; Validate
        (asserts! (> amount u0) ERR-INVALID-PARAMETERS)

        ;; Transfer STX to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        ;; Update escrow balance
        (map-set ProposalFunds proposal-id
            { escrow-balance: (+ (get escrow-balance current-escrow) amount) }
        )

        (ok true)
    )
)

;; Cast a vote on a proposal
(define-public (vote (proposal-id uint) (vote-yes bool))
    (let
        (
            (proposal (unwrap! (map-get? Proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (voter-info (unwrap! (map-get? RegisteredVoters tx-sender) ERR-NOT-AUTHORIZED))
            (voting-power (get voting-power voter-info))
        )
        ;; Validate voting eligibility
        (asserts! (get registered voter-info) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? Votes { proposal-id: proposal-id, voter: tx-sender })) ERR-ALREADY-VOTED)
        (asserts! (<= stacks-block-height (get end-block proposal)) ERR-PROPOSAL-ENDED)

        ;; Record vote
        (map-set Votes { proposal-id: proposal-id, voter: tx-sender } { vote: vote-yes })

        ;; Update vote counts
        (if vote-yes
            (map-set Proposals proposal-id (merge proposal { yes-votes: (+ (get yes-votes proposal) voting-power) }))
            (map-set Proposals proposal-id (merge proposal { no-votes: (+ (get no-votes proposal) voting-power) }))
        )

        (ok true)
    )
)

;; Execute a passed proposal and release funds
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? Proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (escrow (unwrap! (map-get? ProposalFunds proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
            (required-quorum (/ (* (var-get total-registered-voters) QUORUM-PERCENTAGE) u100))
            (approval-percentage (if (> total-votes u0) (/ (* (get yes-votes proposal) u100) total-votes) u0))
        )
        ;; Validate execution conditions
        (asserts! (> stacks-block-height (get end-block proposal)) ERR-PROPOSAL-ACTIVE)
        (asserts! (not (get executed proposal)) ERR-FUNDS-ALREADY-RELEASED)
        (asserts! (>= total-votes required-quorum) ERR-PROPOSAL-NOT-PASSED)
        (asserts! (>= approval-percentage PASS-THRESHOLD) ERR-PROPOSAL-NOT-PASSED)

        ;; Mark as executed
        (map-set Proposals proposal-id (merge proposal { executed: true }))

        (ok true)
    )
)

;; Release escrowed funds to proposal implementer (can only be called after execution)
(define-public (release-funds (proposal-id uint) (recipient principal))
    (let
        (
            (proposal (unwrap! (map-get? Proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (escrow (unwrap! (map-get? ProposalFunds proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (escrow-balance (get escrow-balance escrow))
        )
        ;; Validate release conditions
        (asserts! (get executed proposal) ERR-PROPOSAL-NOT-PASSED)
        (asserts! (not (get funds-released proposal)) ERR-FUNDS-ALREADY-RELEASED)
        (asserts! (> escrow-balance u0) ERR-INSUFFICIENT-FUNDS)
        (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-eq tx-sender (get proposer proposal))) ERR-NOT-AUTHORIZED)

        ;; Transfer funds from contract to recipient
        (try! (as-contract (stx-transfer? escrow-balance tx-sender recipient)))

        ;; Update state
        (map-set Proposals proposal-id (merge proposal { funds-released: true }))
        (map-set ProposalFunds proposal-id { escrow-balance: u0 })

        (ok escrow-balance)
    )
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? Proposals proposal-id))
)

;; Get proposal escrow balance
(define-read-only (get-proposal-escrow (proposal-id uint))
    (ok (map-get? ProposalFunds proposal-id))
)

;; Check if user has voted on a proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
    (ok (is-some (map-get? Votes { proposal-id: proposal-id, voter: voter })))
)

;; Get voter information
(define-read-only (get-voter-info (voter principal))
    (ok (map-get? RegisteredVoters voter))
)

;; Get total number of proposals
(define-read-only (get-proposal-count)
    (ok (var-get proposal-counter))
)

;; Get total registered voters
(define-read-only (get-total-voters)
    (ok (var-get total-registered-voters))
)

;; Check if proposal passed
(define-read-only (is-proposal-passed (proposal-id uint))
    (match (map-get? Proposals proposal-id)
        proposal
        (let
            (
                (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
                (required-quorum (/ (* (var-get total-registered-voters) QUORUM-PERCENTAGE) u100))
                (approval-percentage (if (> total-votes u0) (/ (* (get yes-votes proposal) u100) total-votes) u0))
            )
            (ok (and
                (> stacks-block-height (get end-block proposal))
                (>= total-votes required-quorum)
                (>= approval-percentage PASS-THRESHOLD)
            ))
        )
        (ok false)
    )
)

;; Get voting status for a proposal
(define-read-only (get-voting-status (proposal-id uint))
    (match (map-get? Proposals proposal-id)
        proposal
        (let
            (
                (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
                (required-quorum (/ (* (var-get total-registered-voters) QUORUM-PERCENTAGE) u100))
                (approval-percentage (if (> total-votes u0) (/ (* (get yes-votes proposal) u100) total-votes) u0))
            )
            (ok {
                yes-votes: (get yes-votes proposal),
                no-votes: (get no-votes proposal),
                total-votes: total-votes,
                required-quorum: required-quorum,
                approval-percentage: approval-percentage,
                is-active: (<= stacks-block-height (get end-block proposal)),
                has-passed: (and
                    (> stacks-block-height (get end-block proposal))
                    (>= total-votes required-quorum)
                    (>= approval-percentage PASS-THRESHOLD)
                )
            })
        )
        ERR-PROPOSAL-NOT-FOUND
    )
)
