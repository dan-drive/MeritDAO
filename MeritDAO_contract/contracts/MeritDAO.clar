;; title: MeritDAO
;; version: 1.0.0
;; summary: Excellence recognition protocol for professional achievements
;; description: Peer-driven voting system with tokenized recognition and reputation accumulation

;; traits
;;

;; token definitions
;; MERIT token - fungible token for recognition rewards
(define-fungible-token merit-token)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-VOTED (err u101))
(define-constant ERR-NOMINATION-NOT-FOUND (err u102))
(define-constant ERR-VOTING-CLOSED (err u103))
(define-constant ERR-SELF-NOMINATION (err u104))
(define-constant ERR-SELF-VOTE (err u105))
(define-constant ERR-INSUFFICIENT-REPUTATION (err u106))
(define-constant ERR-NOMINATION-EXISTS (err u107))
(define-constant ERR-INVALID-CATEGORY (err u108))
(define-constant ERR-ALREADY-CLAIMED (err u109))

;; Voting parameters
(define-constant VOTING-PERIOD u144) ;; ~24 hours in blocks (assuming 10 min blocks)
(define-constant MIN-VOTES-THRESHOLD u3) ;; Minimum votes needed for recognition
(define-constant BASE-MERIT-REWARD u100) ;; Base MERIT tokens for recognition
(define-constant VOTER-REWARD u10) ;; MERIT tokens for participating in voting
(define-constant REPUTATION-PER-RECOGNITION u50) ;; Reputation points per recognition

;; data vars
(define-data-var nomination-nonce uint u0)
(define-data-var total-recognitions uint u0)

;; data maps

;; Member reputation tracking
(define-map member-reputation principal uint)

;; Nomination structure
(define-map nominations
  uint
  {
    nominee: principal,
    nominator: principal,
    category: (string-ascii 50),
    description: (string-utf8 500),
    created-at: uint,
    vote-count: uint,
    is-recognized: bool,
    is-active: bool
  }
)

;; Track who voted on which nomination
(define-map votes
  { nomination-id: uint, voter: principal }
  { voted-at: uint, vote-weight: uint }
)

;; Track voter participation for rewards
(define-map voter-rewards-claimed
  { nomination-id: uint, voter: principal }
  bool
)

;; Track if nominee claimed their recognition reward
(define-map recognition-claimed
  uint
  bool
)

;; Achievement categories with multipliers
(define-map category-multipliers
  (string-ascii 50)
  uint
)

;; Member achievement history
(define-map member-achievements
  principal
  (list 50 uint)
)

;; public functions

;; Initialize category multipliers (owner only)
(define-public (set-category-multiplier (category (string-ascii 50)) (multiplier uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set category-multipliers category multiplier))
  )
)

;; Create a new nomination for professional excellence
(define-public (create-nomination
    (nominee principal)
    (category (string-ascii 50))
    (description (string-utf8 500)))
  (let
    (
      (nomination-id (var-get nomination-nonce))
      (nominator-reputation (default-to u0 (map-get? member-reputation tx-sender)))
    )
    ;; Cannot nominate yourself
    (asserts! (not (is-eq tx-sender nominee)) ERR-SELF-NOMINATION)

    ;; Create the nomination
    (map-set nominations nomination-id
      {
        nominee: nominee,
        nominator: tx-sender,
        category: category,
        description: description,
        created-at: stacks-block-height,
        vote-count: u0,
        is-recognized: false,
        is-active: true
      }
    )

    ;; Increment nonce
    (var-set nomination-nonce (+ nomination-id u1))

    ;; Give nominator a small reputation boost for participation
    (map-set member-reputation tx-sender (+ nominator-reputation u5))

    (ok nomination-id)
  )
)

;; Vote for a nomination
(define-public (vote-for-nomination (nomination-id uint))
  (let
    (
      (nomination (unwrap! (map-get? nominations nomination-id) ERR-NOMINATION-NOT-FOUND))
      (voter-reputation (default-to u0 (map-get? member-reputation tx-sender)))
      (vote-weight (calculate-vote-weight voter-reputation))
      (current-votes (get vote-count nomination))
    )
    ;; Check nomination is still active
    (asserts! (get is-active nomination) ERR-VOTING-CLOSED)

    ;; Check voting period hasn't expired
    (asserts! (< stacks-block-height (+ (get created-at nomination) VOTING-PERIOD)) ERR-VOTING-CLOSED)

    ;; Cannot vote for yourself
    (asserts! (not (is-eq tx-sender (get nominee nomination))) ERR-SELF-VOTE)

    ;; Check if already voted
    (asserts! (is-none (map-get? votes { nomination-id: nomination-id, voter: tx-sender })) ERR-ALREADY-VOTED)

    ;; Record the vote
    (map-set votes
      { nomination-id: nomination-id, voter: tx-sender }
      { voted-at: stacks-block-height, vote-weight: vote-weight }
    )

    ;; Update vote count with weighted vote
    (map-set nominations nomination-id
      (merge nomination { vote-count: (+ current-votes vote-weight) })
    )

    ;; Give voter reputation for participating
    (map-set member-reputation tx-sender (+ voter-reputation u2))

    (ok vote-weight)
  )
)

;; Finalize a nomination after voting period
(define-public (finalize-nomination (nomination-id uint))
  (let
    (
      (nomination (unwrap! (map-get? nominations nomination-id) ERR-NOMINATION-NOT-FOUND))
      (nominee (get nominee nomination))
      (current-reputation (default-to u0 (map-get? member-reputation nominee)))
      (category-mult (default-to u100 (map-get? category-multipliers (get category nomination))))
    )
    ;; Check voting period has ended
    (asserts! (>= stacks-block-height (+ (get created-at nomination) VOTING-PERIOD)) ERR-VOTING-CLOSED)

    ;; Check nomination is still active
    (asserts! (get is-active nomination) ERR-VOTING-CLOSED)

    ;; Check if meets threshold
    (if (>= (get vote-count nomination) MIN-VOTES-THRESHOLD)
      (begin
        ;; Mark as recognized
        (map-set nominations nomination-id
          (merge nomination { is-recognized: true, is-active: false })
        )

        ;; Update nominee reputation
        (map-set member-reputation nominee
          (+ current-reputation REPUTATION-PER-RECOGNITION))

        ;; Increment total recognitions
        (var-set total-recognitions (+ (var-get total-recognitions) u1))

        ;; Add to member achievements
        (add-achievement-to-member nominee nomination-id)

        (ok true)
      )
      (begin
        ;; Did not meet threshold, just close the nomination
        (map-set nominations nomination-id
          (merge nomination { is-active: false })
        )
        (ok false)
      )
    )
  )
)

;; Claim MERIT tokens for a recognized achievement
(define-public (claim-recognition-reward (nomination-id uint))
  (let
    (
      (nomination (unwrap! (map-get? nominations nomination-id) ERR-NOMINATION-NOT-FOUND))
      (category-mult (default-to u100 (map-get? category-multipliers (get category nomination))))
      (reward-amount (/ (* BASE-MERIT-REWARD category-mult) u100))
    )
    ;; Must be the nominee
    (asserts! (is-eq tx-sender (get nominee nomination)) ERR-NOT-AUTHORIZED)

    ;; Must be recognized
    (asserts! (get is-recognized nomination) ERR-NOMINATION-NOT-FOUND)

    ;; Check not already claimed
    (asserts! (not (default-to false (map-get? recognition-claimed nomination-id))) ERR-ALREADY-CLAIMED)

    ;; Mark as claimed
    (map-set recognition-claimed nomination-id true)

    ;; Mint MERIT tokens to nominee
    (try! (ft-mint? merit-token reward-amount tx-sender))

    (ok reward-amount)
  )
)

;; Claim voter reward for participating in a finalized nomination
(define-public (claim-voter-reward (nomination-id uint))
  (let
    (
      (nomination (unwrap! (map-get? nominations nomination-id) ERR-NOMINATION-NOT-FOUND))
      (vote-record (unwrap! (map-get? votes { nomination-id: nomination-id, voter: tx-sender }) ERR-NOT-AUTHORIZED))
    )
    ;; Nomination must be finalized (not active)
    (asserts! (not (get is-active nomination)) ERR-VOTING-CLOSED)

    ;; Check not already claimed
    (asserts! (not (default-to false (map-get? voter-rewards-claimed { nomination-id: nomination-id, voter: tx-sender }))) ERR-ALREADY-CLAIMED)

    ;; Mark as claimed
    (map-set voter-rewards-claimed { nomination-id: nomination-id, voter: tx-sender } true)

    ;; Mint voter reward
    (try! (ft-mint? merit-token VOTER-REWARD tx-sender))

    (ok VOTER-REWARD)
  )
)

;; Transfer MERIT tokens
(define-public (transfer-merit (amount uint) (recipient principal))
  (ft-transfer? merit-token amount tx-sender recipient)
)

;; read only functions

;; Get nomination details
(define-read-only (get-nomination (nomination-id uint))
  (map-get? nominations nomination-id)
)

;; Get member reputation
(define-read-only (get-reputation (member principal))
  (default-to u0 (map-get? member-reputation member))
)

;; Check if user has voted on a nomination
(define-read-only (has-voted (nomination-id uint) (voter principal))
  (is-some (map-get? votes { nomination-id: nomination-id, voter: voter }))
)

;; Get vote details
(define-read-only (get-vote (nomination-id uint) (voter principal))
  (map-get? votes { nomination-id: nomination-id, voter: voter })
)

;; Get total nominations created
(define-read-only (get-total-nominations)
  (var-get nomination-nonce)
)

;; Get total recognitions awarded
(define-read-only (get-total-recognitions)
  (var-get total-recognitions)
)

;; Get MERIT token balance
(define-read-only (get-merit-balance (account principal))
  (ft-get-balance merit-token account)
)

;; Check if voting is still open for a nomination
(define-read-only (is-voting-open (nomination-id uint))
  (match (map-get? nominations nomination-id)
    nomination (and
      (get is-active nomination)
      (< stacks-block-height (+ (get created-at nomination) VOTING-PERIOD))
    )
    false
  )
)

;; Get category multiplier
(define-read-only (get-category-multiplier (category (string-ascii 50)))
  (default-to u100 (map-get? category-multipliers category))
)

;; Get member achievements list
(define-read-only (get-member-achievements (member principal))
  (default-to (list) (map-get? member-achievements member))
)

;; Calculate vote weight based on reputation
(define-read-only (calculate-vote-weight (reputation uint))
  (if (>= reputation u500)
    u5
    (if (>= reputation u200)
      u3
      (if (>= reputation u50)
        u2
        u1
      )
    )
  )
)

;; private functions

;; Add achievement to member's history
(define-private (add-achievement-to-member (member principal) (nomination-id uint))
  (let
    (
      (current-achievements (default-to (list) (map-get? member-achievements member)))
    )
    (map-set member-achievements member
      (unwrap! (as-max-len? (append current-achievements nomination-id) u50) false)
    )
    true
  )
)
