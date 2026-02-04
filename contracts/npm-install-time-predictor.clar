;; title: npm-install-time-predictor
;; version: 1.0.0
;; summary: Predicts npm installation time based on dependency count and historical data
;; description: This contract manages project registrations, tracks installation times,
;;              and provides predictions for npm install duration based on dependency metrics.

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROJECT-NOT-FOUND (err u101))
(define-constant ERR-PROJECT-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-DEPENDENCY-COUNT (err u103))
(define-constant ERR-INVALID-TIME (err u104))
(define-constant ERR-NO-HISTORY (err u105))

;; Time categories in seconds
(define-constant COFFEE-BREAK-THRESHOLD u300)     ;; 5 minutes
(define-constant LUNCH-BREAK-THRESHOLD u1800)     ;; 30 minutes
(define-constant VACATION-THRESHOLD u7200)        ;; 2 hours

;; Prediction coefficients (multiplied by 1000 for precision)
(define-constant BASE-TIME-COEFFICIENT u100)       ;; 0.1 seconds per dependency
(define-constant NETWORK-FACTOR u50)              ;; Network overhead factor
(define-constant DISK-IO-FACTOR u75)              ;; Disk I/O overhead factor

;; Data Variables
(define-data-var total-projects uint u0)
(define-data-var total-installations uint u0)
(define-data-var global-avg-time uint u0)

;; Data Maps
(define-map projects
  { project-id: (string-ascii 50) }
  {
    owner: principal,
    dependency-count: uint,
    install-path: (string-ascii 100),
    total-installs: uint,
    avg-install-time: uint,
    last-install-time: uint,
    created-at: uint,
    is-active: bool
  }
)

(define-map installation-history
  { project-id: (string-ascii 50), install-number: uint }
  {
    install-time: uint,
    dependency-count: uint,
    timestamp: uint,
    network-quality: uint  ;; 1-10 scale
  }
)

(define-map project-recommendations
  { project-id: (string-ascii 50) }
  {
    recommendation-type: (string-ascii 20),
    message: (string-ascii 200),
    severity: uint  ;; 1-5 scale
  }
)

;; Private Functions

(define-private (calculate-base-prediction (dep-count uint))
  (/ (* dep-count BASE-TIME-COEFFICIENT) u1000)
)

(define-private (apply-network-overhead (base-time uint) (network-quality uint))
  (let ((overhead (/ (* base-time NETWORK-FACTOR) u1000)))
    (if (< network-quality u5)
      (+ base-time (* overhead u2))
      (+ base-time overhead)
    )
  )
)

(define-private (apply-disk-overhead (time-with-network uint) (dep-count uint))
  (let ((disk-overhead (/ (* dep-count DISK-IO-FACTOR) u1000)))
    (+ time-with-network disk-overhead)
  )
)

(define-private (categorize-wait-time (predicted-time uint))
  (if (<= predicted-time COFFEE-BREAK-THRESHOLD)
    "coffee-break"
    (if (<= predicted-time LUNCH-BREAK-THRESHOLD)
      "lunch-break"
      (if (<= predicted-time VACATION-THRESHOLD)
        "long-break"
        "vacation"
      )
    )
  )
)

(define-private (update-global-average (new-time uint))
  (let (
    (current-avg (var-get global-avg-time))
    (total-installs (var-get total-installations))
    (new-avg (/ (+ (* current-avg total-installs) new-time) (+ total-installs u1)))
  )
    (var-set global-avg-time new-avg)
  )
)

;; Public Functions

(define-public (register-project 
  (project-id (string-ascii 50))
  (dependency-count uint)
  (install-path (string-ascii 100))
)
  (let ((existing-project (map-get? projects { project-id: project-id })))
    (asserts! (is-none existing-project) ERR-PROJECT-ALREADY-EXISTS)
    (asserts! (> dependency-count u0) ERR-INVALID-DEPENDENCY-COUNT)
    
    (map-set projects
      { project-id: project-id }
      {
        owner: tx-sender,
        dependency-count: dependency-count,
        install-path: install-path,
        total-installs: u0,
        avg-install-time: u0,
        last-install-time: u0,
        created-at: stacks-block-height,
        is-active: true
      }
    )
    
    (var-set total-projects (+ (var-get total-projects) u1))
    (ok true)
  )
)

(define-public (record-installation
  (project-id (string-ascii 50))
  (install-time uint)
  (network-quality uint)
)
  (let (
    (project (unwrap! (map-get? projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
    (install-number (+ (get total-installs project) u1))
  )
    (asserts! (> install-time u0) ERR-INVALID-TIME)
    (asserts! (and (>= network-quality u1) (<= network-quality u10)) ERR-INVALID-TIME)
    
    ;; Record in history
    (map-set installation-history
      { project-id: project-id, install-number: install-number }
      {
        install-time: install-time,
        dependency-count: (get dependency-count project),
        timestamp: stacks-block-height,
        network-quality: network-quality
      }
    )
    
    ;; Update project stats
    (let (
      (current-avg (get avg-install-time project))
      (total-installs (get total-installs project))
      (new-avg (/ (+ (* current-avg total-installs) install-time) install-number))
    )
      (map-set projects
        { project-id: project-id }
        (merge project {
          total-installs: install-number,
          avg-install-time: new-avg,
          last-install-time: install-time
        })
      )
    )
    
    ;; Update global statistics
    (var-set total-installations (+ (var-get total-installations) u1))
    (update-global-average install-time)
    
    (ok install-number)
  )
)

(define-public (predict-install-time
  (project-id (string-ascii 50))
  (network-quality uint)
)
  (let (
    (project (unwrap! (map-get? projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
    (dep-count (get dependency-count project))
  )
    (asserts! (and (>= network-quality u1) (<= network-quality u10)) ERR-INVALID-TIME)
    
    (let (
      (base-prediction (calculate-base-prediction dep-count))
      (with-network (apply-network-overhead base-prediction network-quality))
      (final-prediction (apply-disk-overhead with-network dep-count))
    )
      (ok {
        predicted-time: final-prediction,
        category: (categorize-wait-time final-prediction),
        dependency-count: dep-count
      })
    )
  )
)

(define-public (update-dependency-count
  (project-id (string-ascii 50))
  (new-count uint)
)
  (let ((project (unwrap! (map-get? projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get owner project)) ERR-NOT-AUTHORIZED)
    (asserts! (> new-count u0) ERR-INVALID-DEPENDENCY-COUNT)
    
    (map-set projects
      { project-id: project-id }
      (merge project { dependency-count: new-count })
    )
    (ok true)
  )
)

(define-public (deactivate-project (project-id (string-ascii 50)))
  (let ((project (unwrap! (map-get? projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get owner project)) ERR-NOT-AUTHORIZED)
    
    (map-set projects
      { project-id: project-id }
      (merge project { is-active: false })
    )
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-project-info (project-id (string-ascii 50)))
  (ok (unwrap! (map-get? projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
)

(define-read-only (get-installation-record
  (project-id (string-ascii 50))
  (install-number uint)
)
  (ok (unwrap! 
    (map-get? installation-history { project-id: project-id, install-number: install-number })
    ERR-NO-HISTORY
  ))
)

(define-read-only (get-global-stats)
  (ok {
    total-projects: (var-get total-projects),
    total-installations: (var-get total-installations),
    global-avg-time: (var-get global-avg-time)
  })
)

(define-read-only (estimate-quick-prediction (dependency-count uint))
  (let (
    (base-time (calculate-base-prediction dependency-count))
    (with-network (apply-network-overhead base-time u5))
    (final-time (apply-disk-overhead with-network dependency-count))
  )
    (ok {
      estimated-time: final-time,
      category: (categorize-wait-time final-time)
    })
  )
)

