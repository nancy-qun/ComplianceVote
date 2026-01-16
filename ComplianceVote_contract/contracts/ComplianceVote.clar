;; title: ComplianceVote
;; version: 1.0.0
;; summary: Decentralized governance contract for industry protocols and compliance requirement voting
;; description: Multi-stakeholder participation system with enforcement oracles for compliance management

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-VOTED (err u102))
(define-constant ERR-VOTING-CLOSED (err u103))
(define-constant ERR-VOTING-STILL-ACTIVE (err u104))
(define-constant ERR-NOT-STAKEHOLDER (err u105))
(define-constant ERR-INVALID-STAKEHOLDER-TYPE (err u106))
(define-constant ERR-PROPOSAL-ALREADY-EXECUTED (err u107))
(define-constant ERR-QUORUM-NOT-REACHED (err u108))
(define-constant ERR-NOT-ORACLE (err u109))
(define-constant ERR-INVALID-PARAMETER (err u110))
(define-constant ERR-ORACLE-ALREADY-EXISTS (err u111))
(define-constant ERR-ORACLE-NOT-FOUND (err u112))

;; Stakeholder types with different voting weights
(define-constant STAKEHOLDER-TYPE-REGULATOR u1)
(define-constant STAKEHOLDER-TYPE-AUDITOR u2)
(define-constant STAKEHOLDER-TYPE-ENTERPRISE u3)
(define-constant STAKEHOLDER-TYPE-COMMUNITY u4)

;; Voting weights per stakeholder type
(define-constant WEIGHT-REGULATOR u100)
(define-constant WEIGHT-AUDITOR u75)
(define-constant WEIGHT-ENTERPRISE u50)
(define-constant WEIGHT-COMMUNITY u25)

;; Proposal states
(define-constant PROPOSAL-STATE-ACTIVE u1)
(define-constant PROPOSAL-STATE-PASSED u2)
(define-constant PROPOSAL-STATE-REJECTED u3)
(define-constant PROPOSAL-STATE-EXECUTED u4)

;; Default governance parameters
(define-constant DEFAULT-VOTING-PERIOD u1440) ;; ~10 days in blocks
(define-constant DEFAULT-QUORUM-PERCENTAGE u30) ;; 30% quorum required

;; data vars
(define-data-var proposal-counter uint u0)
(define-data-var total-stakeholder-weight uint u0)
(define-data-var voting-period uint DEFAULT-VOTING-PERIOD)
(define-data-var quorum-percentage uint DEFAULT-QUORUM-PERCENTAGE)

;; data maps

;; Stakeholder registry
(define-map stakeholders
    principal
    {
        stakeholder-type: uint,
        weight: uint,
        registered-at: uint,
        active: bool
    }
)

;; Enforcement oracles registry
(define-map oracles
    principal
    {
        name: (string-ascii 64),
        registered-at: uint,
        active: bool,
        enforcements-count: uint
    }
)

;; Compliance proposals
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 128),
        description: (string-utf8 1024),
        compliance-category: (string-ascii 64),
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        total-weight-voted: uint,
        state: uint,
        executed: bool,
        execution-data: (optional (buff 256))
    }
)

;; Vote tracking
(define-map votes
    { proposal-id: uint, voter: principal }
    {
        vote: bool,
        weight: uint,
        voted-at: uint
    }
)

;; Enforcement records
(define-map enforcement-records
    { proposal-id: uint, oracle: principal }
    {
        enforced: bool,
        enforced-at: uint,
        enforcement-notes: (string-utf8 256)
    }
)

;; public functions

;; Register a new stakeholder (admin only)
(define-public (register-stakeholder (stakeholder principal) (stakeholder-type uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (and (>= stakeholder-type STAKEHOLDER-TYPE-REGULATOR)
                       (<= stakeholder-type STAKEHOLDER-TYPE-COMMUNITY))
                  ERR-INVALID-STAKEHOLDER-TYPE)
        (let ((weight (get-weight-for-type stakeholder-type)))
            (map-set stakeholders stakeholder {
                stakeholder-type: stakeholder-type,
                weight: weight,
                registered-at: stacks-block-height,
                active: true
            })
            (var-set total-stakeholder-weight (+ (var-get total-stakeholder-weight) weight))
            (ok true)
        )
    )
)

;; Deactivate a stakeholder (admin only)
(define-public (deactivate-stakeholder (stakeholder principal))
    (let ((stakeholder-data (unwrap! (map-get? stakeholders stakeholder) ERR-NOT-STAKEHOLDER)))
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (get active stakeholder-data) ERR-NOT-STAKEHOLDER)
        (map-set stakeholders stakeholder (merge stakeholder-data { active: false }))
        (var-set total-stakeholder-weight (- (var-get total-stakeholder-weight) (get weight stakeholder-data)))
        (ok true)
    )
)

;; Register an enforcement oracle (admin only)
(define-public (register-oracle (oracle principal) (name (string-ascii 64)))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? oracles oracle)) ERR-ORACLE-ALREADY-EXISTS)
        (map-set oracles oracle {
            name: name,
            registered-at: stacks-block-height,
            active: true,
            enforcements-count: u0
        })
        (ok true)
    )
)

;; Deactivate an oracle (admin only)
(define-public (deactivate-oracle (oracle principal))
    (let ((oracle-data (unwrap! (map-get? oracles oracle) ERR-ORACLE-NOT-FOUND)))
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set oracles oracle (merge oracle-data { active: false }))
        (ok true)
    )
)

;; Create a new compliance proposal
(define-public (create-proposal
    (title (string-ascii 128))
    (description (string-utf8 1024))
    (compliance-category (string-ascii 64))
    (execution-data (optional (buff 256))))
    (let (
        (stakeholder-data (unwrap! (map-get? stakeholders tx-sender) ERR-NOT-STAKEHOLDER))
        (proposal-id (+ (var-get proposal-counter) u1))
        (start stacks-block-height)
        (end (+ stacks-block-height (var-get voting-period)))
    )
        (asserts! (get active stakeholder-data) ERR-NOT-STAKEHOLDER)
        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            compliance-category: compliance-category,
            start-block: start,
            end-block: end,
            votes-for: u0,
            votes-against: u0,
            total-weight-voted: u0,
            state: PROPOSAL-STATE-ACTIVE,
            executed: false,
            execution-data: execution-data
        })
        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Cast a vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (stakeholder-data (unwrap! (map-get? stakeholders tx-sender) ERR-NOT-STAKEHOLDER))
        (voter-weight (get weight stakeholder-data))
    )
        (asserts! (get active stakeholder-data) ERR-NOT-STAKEHOLDER)
        (asserts! (is-eq (get state proposal) PROPOSAL-STATE-ACTIVE) ERR-VOTING-CLOSED)
        (asserts! (<= stacks-block-height (get end-block proposal)) ERR-VOTING-CLOSED)
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) ERR-ALREADY-VOTED)

        ;; Record the vote
        (map-set votes { proposal-id: proposal-id, voter: tx-sender } {
            vote: vote-for,
            weight: voter-weight,
            voted-at: stacks-block-height
        })

        ;; Update proposal vote counts
        (if vote-for
            (map-set proposals proposal-id (merge proposal {
                votes-for: (+ (get votes-for proposal) voter-weight),
                total-weight-voted: (+ (get total-weight-voted proposal) voter-weight)
            }))
            (map-set proposals proposal-id (merge proposal {
                votes-against: (+ (get votes-against proposal) voter-weight),
                total-weight-voted: (+ (get total-weight-voted proposal) voter-weight)
            }))
        )
        (ok true)
    )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (quorum-threshold (/ (* (var-get total-stakeholder-weight) (var-get quorum-percentage)) u100))
    )
        (asserts! (is-eq (get state proposal) PROPOSAL-STATE-ACTIVE) ERR-VOTING-CLOSED)
        (asserts! (> stacks-block-height (get end-block proposal)) ERR-VOTING-STILL-ACTIVE)

        ;; Check quorum and determine outcome
        (if (>= (get total-weight-voted proposal) quorum-threshold)
            (if (> (get votes-for proposal) (get votes-against proposal))
                (begin
                    (map-set proposals proposal-id (merge proposal { state: PROPOSAL-STATE-PASSED }))
                    (ok PROPOSAL-STATE-PASSED)
                )
                (begin
                    (map-set proposals proposal-id (merge proposal { state: PROPOSAL-STATE-REJECTED }))
                    (ok PROPOSAL-STATE-REJECTED)
                )
            )
            (begin
                (map-set proposals proposal-id (merge proposal { state: PROPOSAL-STATE-REJECTED }))
                (ok PROPOSAL-STATE-REJECTED)
            )
        )
    )
)

;; Execute a passed proposal (oracle only)
(define-public (execute-proposal (proposal-id uint) (enforcement-notes (string-utf8 256)))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (oracle-data (unwrap! (map-get? oracles tx-sender) ERR-NOT-ORACLE))
    )
        (asserts! (get active oracle-data) ERR-NOT-ORACLE)
        (asserts! (is-eq (get state proposal) PROPOSAL-STATE-PASSED) ERR-VOTING-STILL-ACTIVE)
        (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)

        ;; Mark proposal as executed
        (map-set proposals proposal-id (merge proposal {
            state: PROPOSAL-STATE-EXECUTED,
            executed: true
        }))

        ;; Record enforcement
        (map-set enforcement-records { proposal-id: proposal-id, oracle: tx-sender } {
            enforced: true,
            enforced-at: stacks-block-height,
            enforcement-notes: enforcement-notes
        })

        ;; Update oracle enforcement count
        (map-set oracles tx-sender (merge oracle-data {
            enforcements-count: (+ (get enforcements-count oracle-data) u1)
        }))

        (ok true)
    )
)

;; Update governance parameters (admin only)
(define-public (update-voting-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> new-period u0) ERR-INVALID-PARAMETER)
        (var-set voting-period new-period)
        (ok true)
    )
)

(define-public (update-quorum-percentage (new-quorum uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (and (> new-quorum u0) (<= new-quorum u100)) ERR-INVALID-PARAMETER)
        (var-set quorum-percentage new-quorum)
        (ok true)
    )
)

;; read only functions

;; Get stakeholder information
(define-read-only (get-stakeholder (stakeholder principal))
    (map-get? stakeholders stakeholder)
)

;; Get oracle information
(define-read-only (get-oracle (oracle principal))
    (map-get? oracles oracle)
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote details for a voter on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get enforcement record
(define-read-only (get-enforcement-record (proposal-id uint) (oracle principal))
    (map-get? enforcement-records { proposal-id: proposal-id, oracle: oracle })
)

;; Get current proposal count
(define-read-only (get-proposal-count)
    (var-get proposal-counter)
)

;; Get total stakeholder weight
(define-read-only (get-total-stakeholder-weight)
    (var-get total-stakeholder-weight)
)

;; Get current voting period
(define-read-only (get-voting-period)
    (var-get voting-period)
)

;; Get current quorum percentage
(define-read-only (get-quorum-percentage)
    (var-get quorum-percentage)
)

;; Check if address is a registered active stakeholder
(define-read-only (is-stakeholder (address principal))
    (match (map-get? stakeholders address)
        stakeholder-data (get active stakeholder-data)
        false
    )
)

;; Check if address is a registered active oracle
(define-read-only (is-oracle (address principal))
    (match (map-get? oracles address)
        oracle-data (get active oracle-data)
        false
    )
)

;; Check if voting is still active for a proposal
(define-read-only (is-voting-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (and
            (is-eq (get state proposal) PROPOSAL-STATE-ACTIVE)
            (<= stacks-block-height (get end-block proposal))
        )
        false
    )
)

;; Calculate if quorum is reached for a proposal
(define-read-only (has-quorum (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (let (
            (quorum-threshold (/ (* (var-get total-stakeholder-weight) (var-get quorum-percentage)) u100))
        )
            (>= (get total-weight-voted proposal) quorum-threshold)
        )
        false
    )
)

;; Get contract owner
(define-read-only (get-contract-owner)
    CONTRACT-OWNER
)

;; private functions

;; Get voting weight for a stakeholder type
(define-private (get-weight-for-type (stakeholder-type uint))
    (if (is-eq stakeholder-type STAKEHOLDER-TYPE-REGULATOR)
        WEIGHT-REGULATOR
        (if (is-eq stakeholder-type STAKEHOLDER-TYPE-AUDITOR)
            WEIGHT-AUDITOR
            (if (is-eq stakeholder-type STAKEHOLDER-TYPE-ENTERPRISE)
                WEIGHT-ENTERPRISE
                WEIGHT-COMMUNITY
            )
        )
    )
)
