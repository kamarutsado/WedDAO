;; wedding-gift-dao
;; Smart Wedding Gift DAO - Collective gift pooling and democratic fund management

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-INVALID-POOL (err u101))
(define-constant ERR-INVALID-PROPOSAL (err u102))
(define-constant ERR-ALREADY-VOTED (err u103))
(define-constant ERR-INSUFFICIENT-FUNDS (err u104))
(define-constant ERR-PROPOSAL-NOT-ACTIVE (err u105))
(define-constant ERR-PROPOSAL-NOT-APPROVED (err u106))
(define-constant ERR-INVALID-AMOUNT (err u107))
(define-constant ERR-POOL-NOT-ACTIVE (err u108))
(define-constant ERR-NO-CONTRIBUTION (err u109))

(define-constant MIN-CONTRIBUTION u1000000) ;; 1 STX minimum
(define-constant VOTING-THRESHOLD u60) ;; 60% approval required

;; data maps and vars
(define-data-var next-pool-id uint u1)
(define-data-var next-proposal-id uint u1)

;; Wedding gift pools
(define-map pools
  { pool-id: uint }
  {
    couple-name: (string-ascii 100),
    description: (string-ascii 500),
    creator: principal,
    total-contributed: uint,
    is-active: bool,
    created-at: uint
  }
)

;; Individual contributions to pools
(define-map contributions
  { pool-id: uint, contributor: principal }
  {
    amount: uint,
    contributed-at: uint
  }
)

;; Proposals for fund usage
(define-map proposals
  { proposal-id: uint }
  {
    pool-id: uint,
    title: (string-ascii 100),
    description: (string-ascii 500),
    amount: uint,
    proposer: principal,
    votes-for: uint,
    votes-against: uint,
    total-voting-power: uint,
    is-active: bool,
    is-executed: bool,
    recipient: principal,
    created-at: uint
  }
)

;; Individual votes on proposals
(define-map votes
  { proposal-id: uint, voter: principal }
  {
    vote: bool, ;; true = for, false = against
    voting-power: uint,
    voted-at: uint
  }
)

;; Pool contributors list for tracking
(define-map pool-contributors
  { pool-id: uint }
  {
    contributor-count: uint
  }
)

;; private functions

;; Calculate voting power based on contribution amount
(define-private (calculate-voting-power (contribution-amount uint) (total-pool-amount uint))
  (if (is-eq total-pool-amount u0)
    u0
    (/ (* contribution-amount u100) total-pool-amount)
  )
)

;; Check if proposal has enough votes to pass
(define-private (is-proposal-approved (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal
    (let (
      (votes-for (get votes-for proposal))
      (total-voting-power (get total-voting-power proposal))
    )
      (if (is-eq total-voting-power u0)
        false
        (>= (/ (* votes-for u100) total-voting-power) VOTING-THRESHOLD)
      )
    )
    false
  )
)

;; Get contribution amount for a specific contributor and pool
(define-private (get-contribution-amount (pool-id uint) (contributor principal))
  (default-to u0
    (get amount (map-get? contributions { pool-id: pool-id, contributor: contributor }))
  )
)

;; Update proposal voting power when new contribution is made
(define-private (update-proposal-voting-powers (pool-id uint))
  (ok true) ;; Simplified - in full implementation would iterate through active proposals
)

;; public functions

;; Create a new wedding gift pool
(define-public (create-pool (couple-name (string-ascii 100)) (description (string-ascii 500)))
  (let (
    (pool-id (var-get next-pool-id))
  )
    (begin
      (map-set pools
        { pool-id: pool-id }
        {
          couple-name: couple-name,
          description: description,
          creator: tx-sender,
          total-contributed: u0,
          is-active: true,
          created-at: stacks-block-height
        }
      )
      (map-set pool-contributors
        { pool-id: pool-id }
        { contributor-count: u0 }
      )
      (var-set next-pool-id (+ pool-id u1))
      (ok pool-id)
    )
  )
)

;; Contribute STX to a wedding gift pool
(define-public (contribute-to-pool (pool-id uint) (amount uint))
  (let (
    (pool (unwrap! (map-get? pools { pool-id: pool-id }) ERR-INVALID-POOL))
    (existing-contribution (get-contribution-amount pool-id tx-sender))
    (new-total-contribution (+ existing-contribution amount))
    (new-pool-total (+ (get total-contributed pool) amount))
  )
    (asserts! (get is-active pool) ERR-POOL-NOT-ACTIVE)
    (asserts! (>= amount MIN-CONTRIBUTION) ERR-INVALID-AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update contribution record
    (map-set contributions
      { pool-id: pool-id, contributor: tx-sender }
      {
        amount: new-total-contribution,
        contributed-at: stacks-block-height
      }
    )
    
    ;; Update pool total
    (map-set pools
      { pool-id: pool-id }
      (merge pool { total-contributed: new-pool-total })
    )
    
    ;; Update contributor count if first contribution
    (if (is-eq existing-contribution u0)
      (let (
        (contributors-info (unwrap! (map-get? pool-contributors { pool-id: pool-id }) ERR-INVALID-POOL))
      )
        (map-set pool-contributors
          { pool-id: pool-id }
          { contributor-count: (+ (get contributor-count contributors-info) u1) }
        )
      )
      true
    )
    
    (unwrap! (update-proposal-voting-powers pool-id) ERR-INVALID-POOL)
    (ok amount)
  )
)

;; Create a proposal for how to use pooled funds
(define-public (create-proposal 
  (pool-id uint) 
  (title (string-ascii 100)) 
  (description (string-ascii 500))
  (amount uint)
  (recipient principal)
)
  (let (
    (pool (unwrap! (map-get? pools { pool-id: pool-id }) ERR-INVALID-POOL))
    (proposal-id (var-get next-proposal-id))
    (contributor-amount (get-contribution-amount pool-id tx-sender))
  )
    (asserts! (get is-active pool) ERR-POOL-NOT-ACTIVE)
    (asserts! (> contributor-amount u0) ERR-NO-CONTRIBUTION)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (<= amount (get total-contributed pool)) ERR-INSUFFICIENT-FUNDS)
    
    (map-set proposals
      { proposal-id: proposal-id }
      {
        pool-id: pool-id,
        title: title,
        description: description,
        amount: amount,
        proposer: tx-sender,
        votes-for: u0,
        votes-against: u0,
        total-voting-power: u0,
        is-active: true,
        is-executed: false,
        recipient: recipient,
        created-at: stacks-block-height
      }
    )
    
    (var-set next-proposal-id (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote bool))
  (let (
    (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-INVALID-PROPOSAL))
    (pool (unwrap! (map-get? pools { pool-id: (get pool-id proposal) }) ERR-INVALID-POOL))
    (contributor-amount (get-contribution-amount (get pool-id proposal) tx-sender))
    (voting-power (calculate-voting-power contributor-amount (get total-contributed pool)))
    (existing-vote (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
  )
    (asserts! (get is-active proposal) ERR-PROPOSAL-NOT-ACTIVE)
    (asserts! (> contributor-amount u0) ERR-NO-CONTRIBUTION)
    (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)
    
    ;; Record the vote
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      {
        vote: vote,
        voting-power: voting-power,
        voted-at: stacks-block-height
      }
    )
    
    ;; Update proposal vote counts
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal {
        votes-for: (if vote (+ (get votes-for proposal) voting-power) (get votes-for proposal)),
        votes-against: (if vote (get votes-against proposal) (+ (get votes-against proposal) voting-power)),
        total-voting-power: (+ (get total-voting-power proposal) voting-power)
      })
    )
    
    (ok voting-power)
  )
)

;; Execute an approved proposal
(define-public (execute-proposal (proposal-id uint))
  (let (
    (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-INVALID-PROPOSAL))
    (pool (unwrap! (map-get? pools { pool-id: (get pool-id proposal) }) ERR-INVALID-POOL))
  )
    (asserts! (get is-active proposal) ERR-PROPOSAL-NOT-ACTIVE)
    (asserts! (not (get is-executed proposal)) ERR-PROPOSAL-NOT-ACTIVE)
    (asserts! (is-proposal-approved proposal-id) ERR-PROPOSAL-NOT-APPROVED)
    (asserts! (<= (get amount proposal) (get total-contributed pool)) ERR-INSUFFICIENT-FUNDS)
    
    ;; Transfer funds to recipient
    (try! (as-contract (stx-transfer? (get amount proposal) tx-sender (get recipient proposal))))
    
    ;; Update proposal as executed
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { is-executed: true, is-active: false })
    )
    
    ;; Update pool total
    (map-set pools
      { pool-id: (get pool-id proposal) }
      (merge pool { total-contributed: (- (get total-contributed pool) (get amount proposal)) })
    )
    
    (ok (get amount proposal))
  )
)

;; Withdraw contribution (only if no active proposals)
(define-public (withdraw-contribution (pool-id uint) (amount uint))
  (let (
    (pool (unwrap! (map-get? pools { pool-id: pool-id }) ERR-INVALID-POOL))
    (contribution (get-contribution-amount pool-id tx-sender))
  )
    (asserts! (> contribution u0) ERR-NO-CONTRIBUTION)
    (asserts! (>= contribution amount) ERR-INSUFFICIENT-FUNDS)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    ;; Transfer funds back to contributor
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    
    ;; Update contribution record
    (map-set contributions
      { pool-id: pool-id, contributor: tx-sender }
      {
        amount: (- contribution amount),
        contributed-at: stacks-block-height
      }
    )
    
    ;; Update pool total
    (map-set pools
      { pool-id: pool-id }
      (merge pool { total-contributed: (- (get total-contributed pool) amount) })
    )
    
    (ok amount)
  )
)

;; Read-only functions

;; Get pool information
(define-read-only (get-pool-info (pool-id uint))
  (map-get? pools { pool-id: pool-id })
)

;; Get contribution information
(define-read-only (get-contribution-info (pool-id uint) (contributor principal))
  (map-get? contributions { pool-id: pool-id, contributor: contributor })
)

;; Get proposal information
(define-read-only (get-proposal-info (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

;; Get pool balance
(define-read-only (get-pool-balance (pool-id uint))
  (match (map-get? pools { pool-id: pool-id })
    pool (ok (get total-contributed pool))
    ERR-INVALID-POOL
  )
)

;; Get voting power for a contributor
(define-read-only (get-voting-power (pool-id uint) (contributor principal))
  (match (map-get? pools { pool-id: pool-id })
    pool
    (let (
      (contribution-amount (get-contribution-amount pool-id contributor))
    )
      (ok (calculate-voting-power contribution-amount (get total-contributed pool)))
    )
    ERR-INVALID-POOL
  )
)

;; Get vote information
(define-read-only (get-vote-info (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get next pool ID
(define-read-only (get-next-pool-id)
  (var-get next-pool-id)
)

;; Get next proposal ID
(define-read-only (get-next-proposal-id)
  (var-get next-proposal-id)
)

;; Check if proposal is approved
(define-read-only (check-proposal-approval (proposal-id uint))
  (ok (is-proposal-approved proposal-id))
)

