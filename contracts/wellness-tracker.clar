;; Vital Wellness Tracker Contract
;; Manages user profiles, activity tracking, and wellness progress monitoring

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-activity (err u104))
(define-constant err-invalid-date (err u105))
(define-constant err-streak-broken (err u106))

;; Activity Types
(define-constant activity-exercise u1)
(define-constant activity-nutrition u2)
(define-constant activity-meditation u3)
(define-constant activity-sleep u4)
(define-constant activity-hydration u5)

;; Data Variables
(define-data-var next-user-id uint u1)
(define-data-var next-activity-id uint u1)
(define-data-var total-users uint u0)
(define-data-var total-activities uint u0)
(define-data-var platform-active bool true)

;; Data Maps
(define-map users
  { user-id: uint }
  {
    wallet: principal,
    username: (string-ascii 50),
    registration-date: uint,
    total-points: uint,
    current-streak: uint,
    longest-streak: uint,
    last-activity-date: uint,
    level: uint,
    achievements-unlocked: (list 10 uint)
  }
)

(define-map user-wallets
  { wallet: principal }
  { user-id: uint }
)

(define-map activities
  { activity-id: uint }
  {
    user-id: uint,
    activity-type: uint,
    description: (string-ascii 200),
    points-earned: uint,
    date-completed: uint,
    intensity-level: uint,
    duration-minutes: uint
  }
)

(define-map daily-progress
  { user-id: uint, date: uint }
  {
    activities-completed: uint,
    total-points: uint,
    streak-day: uint,
    goal-achieved: bool
  }
)

(define-map activity-goals
  { user-id: uint, activity-type: uint }
  {
    daily-target: uint,
    weekly-target: uint,
    current-week-progress: uint,
    last-updated: uint
  }
)

(define-map achievements
  { achievement-id: uint }
  {
    name: (string-ascii 50),
    description: (string-ascii 200),
    requirement-type: (string-ascii 30),
    requirement-value: uint,
    points-reward: uint,
    badge-level: uint
  }
)

;; Authorization Functions
(define-private (is-contract-owner (user principal))
  (is-eq user contract-owner)
)

(define-private (is-valid-activity-type (activity-type uint))
  (and (>= activity-type u1) (<= activity-type u5))
)

(define-private (get-current-date)
  u1 ;; Simplified for demo - in production, use block height or oracle
)

;; User Management Functions
(define-public (register-user (username (string-ascii 50)))
  (let (
    (user-id (var-get next-user-id))
    (current-date (get-current-date))
  )
    (asserts! (var-get platform-active) err-unauthorized)
    (asserts! (is-none (map-get? user-wallets { wallet: tx-sender })) err-already-exists)
    (asserts! (> (len username) u0) err-invalid-activity)
    
    (map-set users
      { user-id: user-id }
      {
        wallet: tx-sender,
        username: username,
        registration-date: current-date,
        total-points: u0,
        current-streak: u0,
        longest-streak: u0,
        last-activity-date: u0,
        level: u1,
        achievements-unlocked: (list)
      }
    )
    
    (map-set user-wallets
      { wallet: tx-sender }
      { user-id: user-id }
    )
    
    (var-set next-user-id (+ user-id u1))
    (var-set total-users (+ (var-get total-users) u1))
    
    (ok user-id)
  )
)

;; Activity Logging Functions
(define-public (log-activity (activity-type uint) (description (string-ascii 200)) (intensity uint) (duration uint))
  (let (
    (user-wallet-data (unwrap! (map-get? user-wallets { wallet: tx-sender }) err-not-found))
    (user-id (get user-id user-wallet-data))
    (activity-id (var-get next-activity-id))
    (current-date (get-current-date))
    (base-points (calculate-base-points activity-type intensity duration))
  )
    (asserts! (var-get platform-active) err-unauthorized)
    (asserts! (is-valid-activity-type activity-type) err-invalid-activity)
    (asserts! (> duration u0) err-invalid-activity)
    (asserts! (and (>= intensity u1) (<= intensity u5)) err-invalid-activity)
    
    (map-set activities
      { activity-id: activity-id }
      {
        user-id: user-id,
        activity-type: activity-type,
        description: description,
        points-earned: base-points,
        date-completed: current-date,
        intensity-level: intensity,
        duration-minutes: duration
      }
    )
    
    (var-set next-activity-id (+ activity-id u1))
    (var-set total-activities (+ (var-get total-activities) u1))
    
    ;; Update user progress
    (try! (update-user-progress user-id current-date base-points))
    (unwrap-panic (update-daily-progress user-id current-date))
    
    (ok activity-id)
  )
)

;; Progress Tracking Functions
(define-private (update-user-progress (user-id uint) (date uint) (points uint))
  (let (
    (user-data (unwrap! (map-get? users { user-id: user-id }) err-not-found))
    (new-total-points (+ (get total-points user-data) points))
    (new-streak (calculate-streak user-id date))
    (new-level (calculate-level new-total-points))
  )
    (map-set users
      { user-id: user-id }
      (merge user-data {
        total-points: new-total-points,
        current-streak: new-streak,
        longest-streak: (max new-streak (get longest-streak user-data)),
        last-activity-date: date,
        level: new-level
      })
    )
    
    (ok true)
  )
)

(define-private (update-daily-progress (user-id uint) (date uint))
  (let (
    (existing-progress (default-to
      { activities-completed: u0, total-points: u0, streak-day: u0, goal-achieved: false }
      (map-get? daily-progress { user-id: user-id, date: date })
    ))
  )
    (map-set daily-progress
      { user-id: user-id, date: date }
      {
        activities-completed: (+ (get activities-completed existing-progress) u1),
        total-points: (+ (get total-points existing-progress) u10), ;; Simplified
        streak-day: (+ (get streak-day existing-progress) u1),
        goal-achieved: (>= (+ (get activities-completed existing-progress) u1) u3)
      }
    )
    
    (ok true)
  )
)

;; Goal Management Functions
(define-public (set-activity-goal (activity-type uint) (daily-target uint) (weekly-target uint))
  (let (
    (user-wallet-data (unwrap! (map-get? user-wallets { wallet: tx-sender }) err-not-found))
    (user-id (get user-id user-wallet-data))
    (current-date (get-current-date))
  )
    (asserts! (is-valid-activity-type activity-type) err-invalid-activity)
    (asserts! (> daily-target u0) err-invalid-activity)
    (asserts! (> weekly-target u0) err-invalid-activity)
    
    (map-set activity-goals
      { user-id: user-id, activity-type: activity-type }
      {
        daily-target: daily-target,
        weekly-target: weekly-target,
        current-week-progress: u0,
        last-updated: current-date
      }
    )
    
    (ok true)
  )
)

;; Calculation Functions
(define-private (calculate-base-points (activity-type uint) (intensity uint) (duration uint))
  (let (
    (type-multiplier (if (is-eq activity-type activity-exercise) u2
                     (if (is-eq activity-type activity-meditation) u3
                     u1)))
    (intensity-bonus (* intensity u2))
    (duration-factor (/ duration u10))
  )
    (+ u10 (* type-multiplier (+ intensity-bonus duration-factor)))
  )
)

(define-private (calculate-streak (user-id uint) (current-date uint))
  (let (
    (user-data (unwrap! (map-get? users { user-id: user-id }) u1))
    (last-date (get last-activity-date user-data))
    (current-streak (get current-streak user-data))
  )
    (if (is-eq (- current-date last-date) u1)
        (+ current-streak u1)
        (if (is-eq current-date last-date)
            current-streak
            u1
        )
    )
  )
)

(define-private (calculate-level (total-points uint))
  (if (< total-points u100) u1
  (if (< total-points u500) u2
  (if (< total-points u1000) u3
  (if (< total-points u2500) u4
  u5
  ))))
)

;; Achievement Functions
(define-public (check-achievements (user-id uint))
  (let (
    (user-data (unwrap! (map-get? users { user-id: user-id }) err-not-found))
    (current-achievements (get achievements-unlocked user-data))
  )
    ;; Check streak achievements
    (if (and (>= (get current-streak user-data) u7) (not (contains-achievement current-achievements u1)))
        (unwrap-panic (award-achievement user-id u1))
        u0
    )
    
    ;; Check point achievements
    (if (and (>= (get total-points user-data) u1000) (not (contains-achievement current-achievements u2)))
        (unwrap-panic (award-achievement user-id u2))
        u0
    )
    
    (ok true)
  )
)

(define-private (award-achievement (user-id uint) (achievement-id uint))
  (let (
    (user-data (unwrap! (map-get? users { user-id: user-id }) err-not-found))
    (current-achievements (get achievements-unlocked user-data))
    (new-achievements (unwrap! (as-max-len? (append current-achievements achievement-id) u10) err-invalid-activity))
  )
    (map-set users
      { user-id: user-id }
      (merge user-data { achievements-unlocked: new-achievements })
    )
    
    (ok achievement-id)
  )
)

(define-private (contains-achievement (achievement-list (list 10 uint)) (achievement-id uint))
  (is-some (index-of achievement-list achievement-id))
)

;; Helper Functions
(define-private (get-user-by-wallet (wallet principal))
  (let (
    (user-wallet-data (map-get? user-wallets { wallet: wallet }))
  )
    (match user-wallet-data
      some-data (map-get? users { user-id: (get user-id some-data) })
      none
    )
  )
)

(define-private (max (a uint) (b uint))
  (if (> a b) a b)
)

;; Read-only Functions
(define-read-only (get-user (user-id uint))
  (map-get? users { user-id: user-id })
)

(define-read-only (get-user-by-principal (wallet principal))
  (get-user-by-wallet wallet)
)

(define-read-only (get-activity (activity-id uint))
  (map-get? activities { activity-id: activity-id })
)

(define-read-only (get-daily-progress (user-id uint) (date uint))
  (map-get? daily-progress { user-id: user-id, date: date })
)

(define-read-only (get-activity-goal (user-id uint) (activity-type uint))
  (map-get? activity-goals { user-id: user-id, activity-type: activity-type })
)

(define-read-only (get-platform-stats)
  {
    total-users: (var-get total-users),
    total-activities: (var-get total-activities),
    next-user-id: (var-get next-user-id),
    next-activity-id: (var-get next-activity-id),
    platform-active: (var-get platform-active)
  }
)
