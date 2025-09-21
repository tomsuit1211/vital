;; Vital Rewards Manager Contract
;; Manages point distribution, challenges, and reward system for wellness activities

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-insufficient-balance (err u202))
(define-constant err-invalid-amount (err u203))
(define-constant err-challenge-ended (err u204))
(define-constant err-already-participating (err u205))
(define-constant err-challenge-not-started (err u206))
(define-constant err-unauthorized (err u207))

;; Reward Types
(define-constant reward-daily-bonus u1)
(define-constant reward-streak-bonus u2)
(define-constant reward-challenge-completion u3)
(define-constant reward-achievement-unlock u4)
(define-constant reward-level-up u5)

;; Data Variables
(define-data-var next-challenge-id uint u1)
(define-data-var next-reward-id uint u1)
(define-data-var total-points-distributed uint u0)
(define-data-var platform-treasury uint u100000)
(define-data-var daily-reward-pool uint u1000)

;; Data Maps
(define-map user-balances
  { user: principal }
  {
    vital-points: uint,
    bonus-points: uint,
    total-earned: uint,
    last-claim-date: uint,
    referral-points: uint
  }
)

(define-map challenges
  { challenge-id: uint }
  {
    name: (string-ascii 100),
    description: (string-ascii 300),
    challenge-type: (string-ascii 50),
    start-date: uint,
    end-date: uint,
    target-value: uint,
    reward-pool: uint,
    participants: uint,
    max-participants: uint,
    status: (string-ascii 20)
  }
)

(define-map challenge-participants
  { challenge-id: uint, participant: principal }
  {
    joined-date: uint,
    progress: uint,
    completed: bool,
    reward-claimed: bool,
    final-rank: uint
  }
)

(define-map reward-transactions
  { reward-id: uint }
  {
    recipient: principal,
    reward-type: uint,
    amount: uint,
    source: (string-ascii 50),
    timestamp: uint,
    challenge-id: (optional uint),
    description: (string-ascii 200)
  }
)

(define-map leaderboards
  { period: (string-ascii 20), rank: uint }
  {
    user: principal,
    points: uint,
    activities: uint,
    streak: uint
  }
)

(define-map bonus-multipliers
  { user: principal }
  {
    streak-multiplier: uint,
    level-multiplier: uint,
    challenge-multiplier: uint,
    expires-at: uint
  }
)

;; Authorization Functions
(define-private (is-contract-owner (user principal))
  (is-eq user contract-owner)
)

(define-private (get-current-timestamp)
  u1 ;; Simplified for demo - in production, use block height or oracle
)

;; Balance Management Functions
(define-public (initialize-user-balance (user principal))
  (begin
    (asserts! (is-none (map-get? user-balances { user: user })) err-already-participating)
    
    (map-set user-balances
      { user: user }
      {
        vital-points: u0,
        bonus-points: u0,
        total-earned: u0,
        last-claim-date: u0,
        referral-points: u0
      }
    )
    
    (ok true)
  )
)

(define-public (award-points (recipient principal) (amount uint) (reward-type uint) (source (string-ascii 50)))
  (let (
    (reward-id (var-get next-reward-id))
    (current-time (get-current-timestamp))
    (user-balance (default-to
      { vital-points: u0, bonus-points: u0, total-earned: u0, last-claim-date: u0, referral-points: u0 }
      (map-get? user-balances { user: recipient })
    ))
    (multiplier (get-user-multiplier recipient))
    (final-amount (* amount multiplier))
  )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= final-amount (var-get platform-treasury)) err-insufficient-balance)
    
    ;; Update user balance
    (map-set user-balances
      { user: recipient }
      (merge user-balance {
        vital-points: (+ (get vital-points user-balance) final-amount),
        total-earned: (+ (get total-earned user-balance) final-amount)
      })
    )
    
    ;; Record reward transaction
    (map-set reward-transactions
      { reward-id: reward-id }
      {
        recipient: recipient,
        reward-type: reward-type,
        amount: final-amount,
        source: source,
        timestamp: current-time,
        challenge-id: none,
        description: "Points awarded for wellness activity"
      }
    )
    
    (var-set next-reward-id (+ reward-id u1))
    (var-set total-points-distributed (+ (var-get total-points-distributed) final-amount))
    (var-set platform-treasury (- (var-get platform-treasury) final-amount))
    
    (ok reward-id)
  )
)

;; Challenge Management Functions
(define-public (create-challenge (name (string-ascii 100)) (description (string-ascii 300)) (challenge-type (string-ascii 50)) (duration-days uint) (target-value uint) (reward-pool uint) (max-participants uint))
  (let (
    (challenge-id (var-get next-challenge-id))
    (current-time (get-current-timestamp))
    (end-date (+ current-time duration-days))
  )
    (asserts! (is-contract-owner tx-sender) err-owner-only)
    (asserts! (> duration-days u0) err-invalid-amount)
    (asserts! (> target-value u0) err-invalid-amount)
    (asserts! (> reward-pool u0) err-invalid-amount)
    (asserts! (<= reward-pool (var-get platform-treasury)) err-insufficient-balance)
    
    (map-set challenges
      { challenge-id: challenge-id }
      {
        name: name,
        description: description,
        challenge-type: challenge-type,
        start-date: current-time,
        end-date: end-date,
        target-value: target-value,
        reward-pool: reward-pool,
        participants: u0,
        max-participants: max-participants,
        status: "active"
      }
    )
    
    (var-set next-challenge-id (+ challenge-id u1))
    (var-set platform-treasury (- (var-get platform-treasury) reward-pool))
    
    (ok challenge-id)
  )
)

(define-public (join-challenge (challenge-id uint))
  (let (
    (challenge-data (unwrap! (map-get? challenges { challenge-id: challenge-id }) err-not-found))
    (current-time (get-current-timestamp))
    (participant-key { challenge-id: challenge-id, participant: tx-sender })
  )
    (asserts! (is-none (map-get? challenge-participants participant-key)) err-already-participating)
    (asserts! (is-eq (get status challenge-data) "active") err-challenge-ended)
    (asserts! (<= current-time (get end-date challenge-data)) err-challenge-ended)
    (asserts! (< (get participants challenge-data) (get max-participants challenge-data)) err-already-participating)
    
    ;; Add participant
    (map-set challenge-participants
      participant-key
      {
        joined-date: current-time,
        progress: u0,
        completed: false,
        reward-claimed: false,
        final-rank: u0
      }
    )
    
    ;; Update challenge participant count
    (map-set challenges
      { challenge-id: challenge-id }
      (merge challenge-data { participants: (+ (get participants challenge-data) u1) })
    )
    
    (ok true)
  )
)

(define-public (update-challenge-progress (challenge-id uint) (participant principal) (progress-value uint))
  (let (
    (challenge-data (unwrap! (map-get? challenges { challenge-id: challenge-id }) err-not-found))
    (participant-key { challenge-id: challenge-id, participant: participant })
    (participant-data (unwrap! (map-get? challenge-participants participant-key) err-not-found))
    (current-time (get-current-timestamp))
  )
    (asserts! (is-eq (get status challenge-data) "active") err-challenge-ended)
    (asserts! (<= current-time (get end-date challenge-data)) err-challenge-ended)
    
    ;; Update progress
    (map-set challenge-participants
      participant-key
      (merge participant-data {
        progress: progress-value,
        completed: (>= progress-value (get target-value challenge-data))
      })
    )
    
    ;; Award completion bonus if target reached
    (if (>= progress-value (get target-value challenge-data))
        (unwrap-panic (award-challenge-completion-bonus challenge-id participant))
        u0
    )
    
    (ok true)
  )
)

;; Bonus and Multiplier Functions
(define-public (apply-streak-bonus (user principal) (streak-days uint))
  (let (
    (multiplier (calculate-streak-multiplier streak-days))
    (bonus-amount (* u10 multiplier))
    (current-time (get-current-timestamp))
  )
    (map-set bonus-multipliers
      { user: user }
      {
        streak-multiplier: multiplier,
        level-multiplier: u100,
        challenge-multiplier: u100,
        expires-at: (+ current-time u7)
      }
    )
    
    (try! (award-points user bonus-amount reward-streak-bonus "streak-bonus"))
    
    (ok multiplier)
  )
)

(define-public (claim-daily-reward)
  (let (
    (user-balance (default-to
      { vital-points: u0, bonus-points: u0, total-earned: u0, last-claim-date: u0, referral-points: u0 }
      (map-get? user-balances { user: tx-sender })
    ))
    (current-time (get-current-timestamp))
    (last-claim (get last-claim-date user-balance))
    (daily-reward u50)
  )
    (asserts! (not (is-eq current-time last-claim)) err-already-participating)
    (asserts! (>= (var-get daily-reward-pool) daily-reward) err-insufficient-balance)
    
    (map-set user-balances
      { user: tx-sender }
      (merge user-balance {
        vital-points: (+ (get vital-points user-balance) daily-reward),
        bonus-points: (+ (get bonus-points user-balance) daily-reward),
        last-claim-date: current-time
      })
    )
    
    (var-set daily-reward-pool (- (var-get daily-reward-pool) daily-reward))
    
    (ok daily-reward)
  )
)

;; Helper Functions
(define-private (get-user-multiplier (user principal))
  (let (
    (multiplier-data (map-get? bonus-multipliers { user: user }))
    (current-time (get-current-timestamp))
  )
    (match multiplier-data
      some-data (if (> (get expires-at some-data) current-time)
                    (/ (+ (get streak-multiplier some-data) (get level-multiplier some-data)) u2)
                    u100)
      u100
    )
  )
)

(define-private (calculate-streak-multiplier (streak-days uint))
  (if (>= streak-days u30) u200
  (if (>= streak-days u14) u150
  (if (>= streak-days u7) u125
  u100
  )))
)

(define-private (award-challenge-completion-bonus (challenge-id uint) (participant principal))
  (let (
    (challenge-data (unwrap! (map-get? challenges { challenge-id: challenge-id }) err-not-found))
    (bonus-amount (/ (get reward-pool challenge-data) (get participants challenge-data)))
  )
    (try! (award-points participant bonus-amount reward-challenge-completion "challenge-completion"))
    
    (ok bonus-amount)
  )
)

;; Leaderboard Functions
(define-public (update-leaderboard (period (string-ascii 20)) (user principal) (points uint) (activities uint) (streak uint))
  (let (
    (rank (calculate-user-rank points activities streak))
  )
    (asserts! (is-contract-owner tx-sender) err-owner-only)
    
    (map-set leaderboards
      { period: period, rank: rank }
      {
        user: user,
        points: points,
        activities: activities,
        streak: streak
      }
    )
    
    (ok rank)
  )
)

(define-private (calculate-user-rank (points uint) (activities uint) (streak uint))
  (let (
    (total-score (+ points (* activities u10) (* streak u5)))
  )
    (if (>= total-score u1000) u1
    (if (>= total-score u500) u2
    (if (>= total-score u250) u3
    (if (>= total-score u100) u4
    u5
    ))))
  )
)

;; Admin Functions
(define-public (replenish-treasury (amount uint))
  (begin
    (asserts! (is-contract-owner tx-sender) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    
    (var-set platform-treasury (+ (var-get platform-treasury) amount))
    
    (ok (var-get platform-treasury))
  )
)

(define-public (end-challenge (challenge-id uint))
  (let (
    (challenge-data (unwrap! (map-get? challenges { challenge-id: challenge-id }) err-not-found))
  )
    (asserts! (is-contract-owner tx-sender) err-owner-only)
    (asserts! (is-eq (get status challenge-data) "active") err-challenge-ended)
    
    (map-set challenges
      { challenge-id: challenge-id }
      (merge challenge-data { status: "ended" })
    )
    
    (ok true)
  )
)

;; Read-only Functions
(define-read-only (get-user-balance (user principal))
  (map-get? user-balances { user: user })
)

(define-read-only (get-challenge (challenge-id uint))
  (map-get? challenges { challenge-id: challenge-id })
)

(define-read-only (get-challenge-participation (challenge-id uint) (participant principal))
  (map-get? challenge-participants { challenge-id: challenge-id, participant: participant })
)

(define-read-only (get-reward-transaction (reward-id uint))
  (map-get? reward-transactions { reward-id: reward-id })
)

(define-read-only (get-leaderboard-entry (period (string-ascii 20)) (rank uint))
  (map-get? leaderboards { period: period, rank: rank })
)

(define-read-only (get-user-multipliers (user principal))
  (map-get? bonus-multipliers { user: user })
)

(define-read-only (get-platform-stats)
  {
    total-points-distributed: (var-get total-points-distributed),
    platform-treasury: (var-get platform-treasury),
    daily-reward-pool: (var-get daily-reward-pool),
    next-challenge-id: (var-get next-challenge-id),
    next-reward-id: (var-get next-reward-id)
  }
)
