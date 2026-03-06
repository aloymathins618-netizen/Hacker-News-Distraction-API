;; comment-thread-time-sink
;; Calculates hours wasted arguing about programming languages
;; Tracks debate threads, participation metrics, and time consumption

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-thread-not-found (err u201))
(define-constant err-invalid-time (err u202))
(define-constant err-already-participating (err u203))
(define-constant err-invalid-depth (err u204))
(define-constant err-invalid-category (err u205))

;; Time calculation constants (in seconds)
(define-constant seconds-per-hour u3600)
(define-constant average-comment-time u300) ;; 5 minutes per comment

;; Maximum thread depth tracking
(define-constant max-thread-depth u50)

;; Data Variables
(define-data-var total-threads uint u0)
(define-data-var total-time-wasted uint u0)
(define-data-var total-participants uint u0)
(define-data-var most-wasted-hours uint u0)

;; Data Maps

;; Store debate threads
(define-map debate-threads
  uint
  {
    creator: principal,
    topic: (string-ascii 100),
    category: (string-ascii 50),
    start-time: uint,
    total-comments: uint,
    total-time-spent: uint,
    depth: uint,
    is-active: bool
  }
)

;; Track user participation in threads
(define-map thread-participants
  { thread-id: uint, user: principal }
  {
    comments-made: uint,
    time-spent: uint,
    first-comment-time: uint,
    last-comment-time: uint,
    position-changes: uint
  }
)

;; Track user overall statistics
(define-map user-waste-stats
  principal
  {
    total-threads-joined: uint,
    total-comments: uint,
    total-time-wasted: uint,
    favorite-category: (string-ascii 50),
    longest-debate: uint
  }
)

;; Category statistics
(define-map category-stats
  (string-ascii 50)
  {
    total-threads: uint,
    total-time: uint,
    avg-thread-length: uint,
    controversy-rating: uint
  }
)

;; Language debate tracking
(define-map language-debates
  (string-ascii 50)
  {
    mentions: uint,
    time-consumed: uint,
    heated-level: uint
  }
)

;; Private Functions

;; Calculate time wasted from comment count
(define-private (calculate-time-from-comments (comment-count uint))
  (* comment-count average-comment-time)
)

;; Validate time value
(define-private (is-valid-time (time uint))
  (> time u0)
)

;; Validate thread depth
(define-private (is-valid-depth (depth uint))
  (and (> depth u0) (<= depth max-thread-depth))
)

;; Convert seconds to hours
(define-private (seconds-to-hours (seconds uint))
  (/ seconds seconds-per-hour)
)

;; Read-only Functions

;; Get total threads created
(define-read-only (get-total-threads)
  (ok (var-get total-threads))
)

;; Get total time wasted globally
(define-read-only (get-global-time-wasted)
  (ok (var-get total-time-wasted))
)

;; Get total participants
(define-read-only (get-total-participants)
  (ok (var-get total-participants))
)

;; Get thread details
(define-read-only (get-thread-details (thread-id uint))
  (ok (map-get? debate-threads thread-id))
)

;; Get user participation in specific thread
(define-read-only (get-user-thread-participation (thread-id uint) (user principal))
  (ok (map-get? thread-participants { thread-id: thread-id, user: user }))
)

;; Get user waste statistics
(define-read-only (get-user-waste-stats (user principal))
  (ok (map-get? user-waste-stats user))
)

;; Get category statistics
(define-read-only (get-category-stats (category (string-ascii 50)))
  (ok (map-get? category-stats category))
)

;; Get language debate stats
(define-read-only (get-language-debate-stats (language (string-ascii 50)))
  (ok (map-get? language-debates language))
)

;; Calculate wasted hours for user
(define-read-only (calculate-wasted-hours (user principal))
  (let
    (
      (stats (default-to
        { total-threads-joined: u0, total-comments: u0, total-time-wasted: u0, 
          favorite-category: "", longest-debate: u0 }
        (map-get? user-waste-stats user)
      ))
    )
    (ok (seconds-to-hours (get total-time-wasted stats)))
  )
)

;; Get thread efficiency (comments per minute)
(define-read-only (get-thread-efficiency (thread-id uint))
  (match (map-get? debate-threads thread-id)
    thread-data
      (if (is-eq (get total-time-spent thread-data) u0)
        (ok u0)
        (ok (/ (* (get total-comments thread-data) u60) 
               (get total-time-spent thread-data)))
      )
    (err err-thread-not-found)
  )
)

;; Calculate productivity loss percentage
(define-read-only (calculate-productivity-loss (user principal) (work-hours uint))
  (let
    (
      (wasted (unwrap! (calculate-wasted-hours user) (err err-invalid-time)))
      (total-hours (+ work-hours wasted))
    )
    (if (is-eq total-hours u0)
      (ok u0)
      (ok (/ (* wasted u100) total-hours))
    )
  )
)

;; Public Functions

;; Create a new debate thread
(define-public (create-debate-thread
  (topic (string-ascii 100))
  (category (string-ascii 50))
  (start-time uint)
)
  (let
    (
      (thread-id (var-get total-threads))
    )
    (asserts! (is-valid-time start-time) err-invalid-time)
    
    (map-set debate-threads thread-id
      {
        creator: tx-sender,
        topic: topic,
        category: category,
        start-time: start-time,
        total-comments: u0,
        total-time-spent: u0,
        depth: u1,
        is-active: true
      }
    )
    
    (var-set total-threads (+ thread-id u1))
    
    ;; Update category stats
    (match (map-get? category-stats category)
      existing
        (map-set category-stats category
          (merge existing { total-threads: (+ (get total-threads existing) u1) })
        )
      (map-set category-stats category
        {
          total-threads: u1,
          total-time: u0,
          avg-thread-length: u0,
          controversy-rating: u50
        }
      )
    )
    
    (ok thread-id)
  )
)

;; Add comment to thread
(define-public (add-comment
  (thread-id uint)
  (comment-time uint)
  (depth uint)
)
  (let
    (
      (thread (unwrap! (map-get? debate-threads thread-id) err-thread-not-found))
      (time-spent (calculate-time-from-comments u1))
      (participant-key { thread-id: thread-id, user: tx-sender })
    )
    (asserts! (get is-active thread) err-thread-not-found)
    (asserts! (is-valid-time comment-time) err-invalid-time)
    (asserts! (is-valid-depth depth) err-invalid-depth)
    
    ;; Update thread
    (map-set debate-threads thread-id
      (merge thread {
        total-comments: (+ (get total-comments thread) u1),
        total-time-spent: (+ (get total-time-spent thread) time-spent),
        depth: (if (> depth (get depth thread)) depth (get depth thread))
      })
    )
    
    ;; Update participant stats
    (match (map-get? thread-participants participant-key)
      existing
        (map-set thread-participants participant-key
          {
            comments-made: (+ (get comments-made existing) u1),
            time-spent: (+ (get time-spent existing) time-spent),
            first-comment-time: (get first-comment-time existing),
            last-comment-time: comment-time,
            position-changes: (+ (get position-changes existing) u1)
          }
        )
      (begin
        (map-set thread-participants participant-key
          {
            comments-made: u1,
            time-spent: time-spent,
            first-comment-time: comment-time,
            last-comment-time: comment-time,
            position-changes: u0
          }
        )
        (var-set total-participants (+ (var-get total-participants) u1))
      )
    )
    
    ;; Update user waste stats
    (match (map-get? user-waste-stats tx-sender)
      existing
        (map-set user-waste-stats tx-sender
          {
            total-threads-joined: (get total-threads-joined existing),
            total-comments: (+ (get total-comments existing) u1),
            total-time-wasted: (+ (get total-time-wasted existing) time-spent),
            favorite-category: (get favorite-category existing),
            longest-debate: (if (> thread-id (get longest-debate existing))
                                thread-id
                                (get longest-debate existing))
          }
        )
      (map-set user-waste-stats tx-sender
        {
          total-threads-joined: u1,
          total-comments: u1,
          total-time-wasted: time-spent,
          favorite-category: (get category thread),
          longest-debate: thread-id
        }
      )
    )
    
    ;; Update global stats
    (var-set total-time-wasted (+ (var-get total-time-wasted) time-spent))
    
    (ok true)
  )
)

;; Close debate thread
(define-public (close-debate-thread (thread-id uint) (end-time uint))
  (let
    (
      (thread (unwrap! (map-get? debate-threads thread-id) err-thread-not-found))
    )
    (asserts! (is-eq tx-sender (get creator thread)) err-owner-only)
    (asserts! (get is-active thread) err-thread-not-found)
    
    (map-set debate-threads thread-id
      (merge thread { is-active: false })
    )
    
    ;; Update category stats
    (match (map-get? category-stats (get category thread))
      existing
        (map-set category-stats (get category thread)
          (merge existing {
            total-time: (+ (get total-time existing) (get total-time-spent thread)),
            avg-thread-length: (/ (+ (get total-time existing) (get total-time-spent thread))
                                   (get total-threads existing))
          })
        )
      true
    )
    
    (ok true)
  )
)

;; Track language mention in debates
(define-public (track-language-mention
  (language (string-ascii 50))
  (time-spent uint)
  (heated-level uint)
)
  (begin
    (asserts! (is-valid-time time-spent) err-invalid-time)
    
    (match (map-get? language-debates language)
      existing
        (map-set language-debates language
          {
            mentions: (+ (get mentions existing) u1),
            time-consumed: (+ (get time-consumed existing) time-spent),
            heated-level: (/ (+ (get heated-level existing) heated-level) u2)
          }
        )
      (map-set language-debates language
        {
          mentions: u1,
          time-consumed: time-spent,
          heated-level: heated-level
        }
      )
    )
    
    (ok true)
  )
)

;; Update user favorite category
(define-public (update-favorite-category (category (string-ascii 50)))
  (match (map-get? user-waste-stats tx-sender)
    existing
      (begin
        (map-set user-waste-stats tx-sender
          (merge existing { favorite-category: category })
        )
        (ok true)
      )
    (err err-thread-not-found)
  )
)

;; title: comment-thread-time-sink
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

