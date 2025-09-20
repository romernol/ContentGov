
;; title: ContentGov
;; version: 1.0.0
;; summary: A transparent voting system for community standards and content policy decisions
;; description: This contract enables community members to propose, vote on, and execute content governance policies

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-PROPOSAL-EXPIRED (err u102))
(define-constant ERR-PROPOSAL-NOT-ACTIVE (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-INSUFFICIENT-VOTING-POWER (err u105))
(define-constant ERR-PROPOSAL-ALREADY-EXECUTED (err u106))
(define-constant ERR-VOTING-PERIOD-NOT-ENDED (err u107))

;; Voting duration in blocks (approximately 1 week at 10-minute blocks)
(define-constant VOTING-DURATION u1008)
;; Minimum votes required for proposal to be valid
(define-constant MIN-VOTES-REQUIRED u10)
;; Percentage threshold for proposal to pass (60%)
(define-constant PASSING-THRESHOLD u60)

;; data vars
(define-data-var next-proposal-id uint u1)

;; data maps
;; Proposal data structure
(define-map proposals
  { proposal-id: uint }
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    category: (string-ascii 50),
    created-at: uint,
    voting-ends-at: uint,
    votes-for: uint,
    votes-against: uint,
    total-votes: uint,
    executed: bool,
    active: bool
  }
)

;; Track individual votes to prevent double voting
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, voting-power: uint }
)

;; Track voting power of community members (could be based on reputation, tokens, etc.)
(define-map voting-power
  { voter: principal }
  { power: uint }
)

;; Track proposal categories and their specific requirements
(define-map category-settings
  { category: (string-ascii 50) }
  { min-voting-power: uint, custom-threshold: (optional uint) }
)

;; public functions

;; Initialize voting power for a community member (only contract owner initially)
(define-public (set-voting-power (voter principal) (power uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (ok (map-set voting-power { voter: voter } { power: power }))
  )
)

;; Create a new governance proposal
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-ascii 500))
  (category (string-ascii 50)))
  (let
    (
      (proposal-id (var-get next-proposal-id))
      (current-block block-height)
      (voting-ends (+ current-block VOTING-DURATION))
      (voter-power (default-to u0 (get power (map-get? voting-power { voter: tx-sender }))))
    )
    (asserts! (> voter-power u0) ERR-INSUFFICIENT-VOTING-POWER)

    ;; Create the proposal
    (map-set proposals
      { proposal-id: proposal-id }
      {
        proposer: tx-sender,
        title: title,
        description: description,
        category: category,
        created-at: current-block,
        voting-ends-at: voting-ends,
        votes-for: u0,
        votes-against: u0,
        total-votes: u0,
        executed: false,
        active: true
      }
    )

    ;; Increment proposal counter
    (var-set next-proposal-id (+ proposal-id u1))

    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
      (voter-power (default-to u0 (get power (map-get? voting-power { voter: tx-sender }))))
      (existing-vote (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
    )

    ;; Validate voting conditions
    (asserts! (get active proposal) ERR-PROPOSAL-NOT-ACTIVE)
    (asserts! (<= block-height (get voting-ends-at proposal)) ERR-PROPOSAL-EXPIRED)
    (asserts! (> voter-power u0) ERR-INSUFFICIENT-VOTING-POWER)
    (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)

    ;; Record the vote
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote-for, voting-power: voter-power }
    )

    ;; Update proposal vote counts
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal
        {
          votes-for: (if vote-for
                       (+ (get votes-for proposal) voter-power)
                       (get votes-for proposal)),
          votes-against: (if vote-for
                           (get votes-against proposal)
                           (+ (get votes-against proposal) voter-power)),
          total-votes: (+ (get total-votes proposal) voter-power)
        }
      )
    )

    (ok true)
  )
)

;; Execute a proposal that has passed voting
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
    )

    ;; Validate execution conditions
    (asserts! (get active proposal) ERR-PROPOSAL-NOT-ACTIVE)
    (asserts! (> block-height (get voting-ends-at proposal)) ERR-VOTING-PERIOD-NOT-ENDED)
    (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)
    (asserts! (>= (get total-votes proposal) MIN-VOTES-REQUIRED) ERR-INSUFFICIENT-VOTING-POWER)

    ;; Check if proposal passed (votes-for > threshold% of total votes)
    (let
      (
        (votes-for (get votes-for proposal))
        (total-votes (get total-votes proposal))
        (percentage (if (> total-votes u0)
                      (/ (* votes-for u100) total-votes)
                      u0))
      )

      (asserts! (>= percentage PASSING-THRESHOLD) (err u108)) ;; ERR-PROPOSAL-FAILED

      ;; Mark proposal as executed
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { executed: true })
      )

      (ok true)
    )
  )
)

;; Deactivate a proposal (only by proposer or contract owner)
(define-public (deactivate-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
    )

    (asserts! (or
      (is-eq tx-sender (get proposer proposal))
      (is-eq tx-sender CONTRACT-OWNER)
    ) ERR-UNAUTHORIZED)

    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { active: false })
    )

    (ok true)
  )
)

;; Set category-specific voting requirements
(define-public (set-category-settings
  (category (string-ascii 50))
  (min-power uint)
  (threshold (optional uint)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (ok (map-set category-settings
      { category: category }
      { min-voting-power: min-power, custom-threshold: threshold }
    ))
  )
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

;; Get vote details for a specific voter and proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get voting power for a community member
(define-read-only (get-voting-power (voter principal))
  (default-to u0 (get power (map-get? voting-power { voter: voter })))
)

;; Get current proposal ID counter
(define-read-only (get-next-proposal-id)
  (var-get next-proposal-id)
)

;; Check if a proposal can be executed
(define-read-only (can-execute-proposal (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal
    (let
      (
        (votes-for (get votes-for proposal))
        (total-votes (get total-votes proposal))
        (percentage (if (> total-votes u0)
                      (/ (* votes-for u100) total-votes)
                      u0))
      )
      (and
        (get active proposal)
        (> block-height (get voting-ends-at proposal))
        (not (get executed proposal))
        (>= (get total-votes proposal) MIN-VOTES-REQUIRED)
        (>= percentage PASSING-THRESHOLD)
      )
    )
    false
  )
)

;; Get proposal voting statistics
(define-read-only (get-proposal-stats (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal
    (let
      (
        (votes-for (get votes-for proposal))
        (votes-against (get votes-against proposal))
        (total-votes (get total-votes proposal))
        (percentage-for (if (> total-votes u0)
                          (/ (* votes-for u100) total-votes)
                          u0))
        (percentage-against (if (> total-votes u0)
                              (/ (* votes-against u100) total-votes)
                              u0))
      )
      (some {
        votes-for: votes-for,
        votes-against: votes-against,
        total-votes: total-votes,
        percentage-for: percentage-for,
        percentage-against: percentage-against,
        can-execute: (can-execute-proposal proposal-id),
        time-remaining: (if (> (get voting-ends-at proposal) block-height)
                          (- (get voting-ends-at proposal) block-height)
                          u0)
      })
    )
    none
  )
)

;; Get category settings
(define-read-only (get-category-settings (category (string-ascii 50)))
  (map-get? category-settings { category: category })
)

;; private functions
;;
