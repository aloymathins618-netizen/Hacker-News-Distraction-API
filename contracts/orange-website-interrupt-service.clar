;; orange-website-interrupt-service
;; Serves controversy precisely when you start focusing
;; Tracks interruption events, controversy levels, and distraction metrics

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-controversy (err u101))
(define-constant err-already-interrupted (err u102))
(define-constant err-session-not-found (err u103))
(define-constant err-invalid-duration (err u104))
(define-constant err-invalid-session (err u105))

;; Maximum controversy level (scale 0-100)
(define-constant max-controversy-level u100)

;; Minimum focus duration before interruption (in seconds)
(define-constant min-focus-duration u60)

;; Data Variables
(define-data-var total-interruptions uint u0)
(define-data-var total-focus-time uint u0)
(define-data-var global-controversy-average uint u0)
(define-data-var service-enabled bool true)

;; Data Maps

;; Store interruption events
(define-map interruption-events
  uint
  {
    user: principal,
    controversy-level: uint,
    timestamp: uint,
    focus-duration: uint,
    topic: (string-ascii 100)
  }
)

;; Track user focus sessions
(define-map focus-sessions
  principal
  {
    session-id: uint,
    start-time: uint,
    total-interruptions: uint,
    current-controversy: uint,
    is-active: bool
  }
)

;; Track user statistics
(define-map user-stats
  principal
  {
    total-interruptions: uint,
    total-focus-time: uint,
    highest-controversy: uint,
    sessions-completed: uint
  }
)

;; Store controversy topics
(define-map controversy-topics
  uint
  {
    topic: (string-ascii 100),
    controversy-score: uint,
    trigger-count: uint
  }
)

;; Private Functions

;; Calculate new controversy average
(define-private (update-controversy-average (new-level uint))
  (let
    (
      (current-avg (var-get global-controversy-average))
      (total-count (var-get total-interruptions))
    )
    (if (is-eq total-count u0)
      (var-set global-controversy-average new-level)
      (var-set global-controversy-average 
        (/ (+ (* current-avg total-count) new-level) (+ total-count u1))
      )
    )
  )
)

;; Validate controversy level
(define-private (is-valid-controversy (level uint))
  (and (>= level u0) (<= level max-controversy-level))
)

;; Read-only Functions

;; Get total interruptions system-wide
(define-read-only (get-total-interruptions)
  (ok (var-get total-interruptions))
)

;; Get global average controversy
(define-read-only (get-average-controversy)
  (ok (var-get global-controversy-average))
)

;; Get service status
(define-read-only (get-service-status)
  (ok (var-get service-enabled))
)

;; Get specific interruption event
(define-read-only (get-interruption-event (event-id uint))
  (ok (map-get? interruption-events event-id))
)

;; Get user focus session
(define-read-only (get-user-session (user principal))
  (ok (map-get? focus-sessions user))
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats user))
)

;; Get controversy topic details
(define-read-only (get-controversy-topic (topic-id uint))
  (ok (map-get? controversy-topics topic-id))
)

;; Calculate productivity score (inverse of interruptions)
(define-read-only (calculate-productivity-score (user principal))
  (let
    (
      (stats (default-to 
        { total-interruptions: u0, total-focus-time: u0, highest-controversy: u0, sessions-completed: u0 }
        (map-get? user-stats user)
      ))
    )
    (if (is-eq (get total-interruptions stats) u0)
      (ok u100)
      (ok (/ (* u100 (get total-focus-time stats)) 
             (+ (get total-interruptions stats) u1)))
    )
  )
)

;; Public Functions

;; Start a new focus session
(define-public (start-focus-session (start-time uint))
  (let
    (
      (session-id (var-get total-interruptions))
      (existing-session (map-get? focus-sessions tx-sender))
    )
    (asserts! (or (is-none existing-session) 
                  (not (get is-active (unwrap-panic existing-session))))
              err-already-interrupted)
    (map-set focus-sessions tx-sender
      {
        session-id: session-id,
        start-time: start-time,
        total-interruptions: u0,
        current-controversy: u0,
        is-active: true
      }
    )
    (ok session-id)
  )
)

;; Trigger an interruption event
(define-public (trigger-interruption 
  (controversy-level uint)
  (current-time uint)
  (topic (string-ascii 100))
)
  (let
    (
      (event-id (var-get total-interruptions))
      (session (unwrap! (map-get? focus-sessions tx-sender) err-session-not-found))
      (focus-duration (- current-time (get start-time session)))
    )
    (asserts! (get is-active session) err-invalid-session)
    (asserts! (is-valid-controversy controversy-level) err-invalid-controversy)
    (asserts! (>= focus-duration min-focus-duration) err-invalid-duration)
    
    ;; Record interruption event
    (map-set interruption-events event-id
      {
        user: tx-sender,
        controversy-level: controversy-level,
        timestamp: current-time,
        focus-duration: focus-duration,
        topic: topic
      }
    )
    
    ;; Update session
    (map-set focus-sessions tx-sender
      (merge session {
        total-interruptions: (+ (get total-interruptions session) u1),
        current-controversy: controversy-level
      })
    )
    
    ;; Update global stats
    (var-set total-interruptions (+ event-id u1))
    (var-set total-focus-time (+ (var-get total-focus-time) focus-duration))
    (update-controversy-average controversy-level)
    
    ;; Update user stats
    (match (map-get? user-stats tx-sender)
      existing-stats
        (map-set user-stats tx-sender
          {
            total-interruptions: (+ (get total-interruptions existing-stats) u1),
            total-focus-time: (+ (get total-focus-time existing-stats) focus-duration),
            highest-controversy: (if (> controversy-level (get highest-controversy existing-stats))
                                     controversy-level
                                     (get highest-controversy existing-stats)),
            sessions-completed: (get sessions-completed existing-stats)
          }
        )
      (map-set user-stats tx-sender
        {
          total-interruptions: u1,
          total-focus-time: focus-duration,
          highest-controversy: controversy-level,
          sessions-completed: u0
        }
      )
    )
    
    (ok event-id)
  )
)

;; End focus session
(define-public (end-focus-session (end-time uint))
  (let
    (
      (session (unwrap! (map-get? focus-sessions tx-sender) err-session-not-found))
      (total-duration (- end-time (get start-time session)))
    )
    (asserts! (get is-active session) err-invalid-session)
    
    ;; Mark session as inactive
    (map-set focus-sessions tx-sender (merge session { is-active: false }))
    
    ;; Update user stats
    (match (map-get? user-stats tx-sender)
      existing-stats
        (map-set user-stats tx-sender
          (merge existing-stats {
            sessions-completed: (+ (get sessions-completed existing-stats) u1)
          })
        )
      true
    )
    
    (ok total-duration)
  )
)

;; Register controversy topic
(define-public (register-controversy-topic 
  (topic-id uint)
  (topic (string-ascii 100))
  (score uint)
)
  (begin
    (asserts! (is-valid-controversy score) err-invalid-controversy)
    (map-set controversy-topics topic-id
      {
        topic: topic,
        controversy-score: score,
        trigger-count: u0
      }
    )
    (ok true)
  )
)

;; Admin: Toggle service
(define-public (toggle-service)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set service-enabled (not (var-get service-enabled)))
    (ok (var-get service-enabled))
  )
)

;; title: orange-website-interrupt-service
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

