;; title: breaking-change-impact-calculator
;; version: 1.0.0
;; summary: Calculates impact scores for dependency version upgrades and breaking changes
;; description: This contract tracks dependency versions, analyzes breaking change patterns,
;;              and predicts build pipeline failure risks from version bumps.

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-DEPENDENCY-NOT-FOUND (err u201))
(define-constant ERR-DEPENDENCY-ALREADY-EXISTS (err u202))
(define-constant ERR-INVALID-VERSION (err u203))
(define-constant ERR-INVALID-SEVERITY (err u204))
(define-constant ERR-NO-INCIDENTS (err u205))
(define-constant ERR-INVALID-IMPACT-SCORE (err u206))

;; Impact severity levels
(define-constant SEVERITY-LOW u1)
(define-constant SEVERITY-MEDIUM u2)
(define-constant SEVERITY-HIGH u3)
(define-constant SEVERITY-CRITICAL u4)
(define-constant SEVERITY-CATASTROPHIC u5)

;; Risk thresholds (scores out of 100)
(define-constant RISK-LOW-THRESHOLD u25)
(define-constant RISK-MEDIUM-THRESHOLD u50)
(define-constant RISK-HIGH-THRESHOLD u75)

;; Change type weights for scoring
(define-constant MAJOR-VERSION-WEIGHT u40)
(define-constant MINOR-VERSION-WEIGHT u20)
(define-constant PATCH-VERSION-WEIGHT u5)
(define-constant FREQUENCY-WEIGHT u30)
(define-constant RECENCY-WEIGHT u10)

;; Data Variables
(define-data-var total-dependencies uint u0)
(define-data-var total-incidents uint u0)
(define-data-var total-upgrades-analyzed uint u0)

;; Data Maps
(define-map dependencies
  { dependency-name: (string-ascii 50) }
  {
    maintainer: principal,
    current-version: (string-ascii 20),
    total-versions: uint,
    breaking-change-count: uint,
    last-breaking-change: uint,
    avg-impact-score: uint,
    is-monitored: bool,
    created-at: uint
  }
)

(define-map version-history
  { dependency-name: (string-ascii 50), version: (string-ascii 20) }
  {
    release-date: uint,
    is-breaking: bool,
    severity: uint,
    affected-systems: uint,
    description: (string-ascii 200)
  }
)

(define-map breaking-incidents
  { dependency-name: (string-ascii 50), incident-id: uint }
  {
    from-version: (string-ascii 20),
    to-version: (string-ascii 20),
    impact-score: uint,
    downtime-duration: uint,
    affected-users: uint,
    resolution-time: uint,
    timestamp: uint,
    severity: uint
  }
)

(define-map upgrade-assessments
  { dependency-name: (string-ascii 50), from-version: (string-ascii 20), to-version: (string-ascii 20) }
  {
    risk-score: uint,
    risk-level: (string-ascii 20),
    predicted-impact: uint,
    recommendation: (string-ascii 200),
    assessed-at: uint
  }
)

;; Private Functions

(define-private (calculate-version-jump-score (change-type (string-ascii 10)))
  (if (is-eq change-type "major")
    MAJOR-VERSION-WEIGHT
    (if (is-eq change-type "minor")
      MINOR-VERSION-WEIGHT
      PATCH-VERSION-WEIGHT
    )
  )
)

(define-private (calculate-frequency-score (breaking-count uint) (total-versions uint))
  (if (is-eq total-versions u0)
    u0
    (let ((frequency-ratio (/ (* breaking-count u100) total-versions)))
      (/ (* frequency-ratio FREQUENCY-WEIGHT) u100)
    )
  )
)

(define-private (calculate-recency-score (last-breaking-change uint) (current-height uint))
  (let ((blocks-since (- current-height last-breaking-change)))
    (if (< blocks-since u1000)
      RECENCY-WEIGHT
      (if (< blocks-since u5000)
        (/ RECENCY-WEIGHT u2)
        (/ RECENCY-WEIGHT u4)
      )
    )
  )
)

(define-private (determine-risk-level (risk-score uint))
  (if (<= risk-score RISK-LOW-THRESHOLD)
    "low"
    (if (<= risk-score RISK-MEDIUM-THRESHOLD)
      "medium"
      (if (<= risk-score RISK-HIGH-THRESHOLD)
        "high"
        "critical"
      )
    )
  )
)

(define-private (generate-recommendation (risk-score uint) (change-type (string-ascii 10)))
  (if (<= risk-score RISK-LOW-THRESHOLD)
    "Safe to upgrade. Low risk of breaking changes."
    (if (<= risk-score RISK-MEDIUM-THRESHOLD)
      "Moderate risk. Test thoroughly in staging environment."
      (if (<= risk-score RISK-HIGH-THRESHOLD)
        "High risk! Extensive testing required. Plan rollback strategy."
        "Critical risk! Upgrade during maintenance window with full team on standby."
      )
    )
  )
)

(define-private (update-dependency-stats
  (dependency-name (string-ascii 50))
  (new-impact-score uint)
)
  (let (
    (dep (unwrap-panic (map-get? dependencies { dependency-name: dependency-name })))
    (current-avg (get avg-impact-score dep))
    (incident-count (get breaking-change-count dep))
    (new-avg (/ (+ (* current-avg incident-count) new-impact-score) (+ incident-count u1)))
  )
    (map-set dependencies
      { dependency-name: dependency-name }
      (merge dep {
        breaking-change-count: (+ incident-count u1),
        avg-impact-score: new-avg,
        last-breaking-change: stacks-block-height
      })
    )
  )
)

;; Public Functions

(define-public (register-dependency
  (dependency-name (string-ascii 50))
  (initial-version (string-ascii 20))
)
  (let ((existing-dep (map-get? dependencies { dependency-name: dependency-name })))
    (asserts! (is-none existing-dep) ERR-DEPENDENCY-ALREADY-EXISTS)
    
    (map-set dependencies
      { dependency-name: dependency-name }
      {
        maintainer: tx-sender,
        current-version: initial-version,
        total-versions: u1,
        breaking-change-count: u0,
        last-breaking-change: u0,
        avg-impact-score: u0,
        is-monitored: true,
        created-at: stacks-block-height
      }
    )
    
    (var-set total-dependencies (+ (var-get total-dependencies) u1))
    (ok true)
  )
)

(define-public (record-version-release
  (dependency-name (string-ascii 50))
  (version (string-ascii 20))
  (is-breaking bool)
  (severity uint)
  (description (string-ascii 200))
)
  (let ((dep (unwrap! (map-get? dependencies { dependency-name: dependency-name }) ERR-DEPENDENCY-NOT-FOUND)))
    (asserts! (and (>= severity u1) (<= severity u5)) ERR-INVALID-SEVERITY)
    
    (map-set version-history
      { dependency-name: dependency-name, version: version }
      {
        release-date: stacks-block-height,
        is-breaking: is-breaking,
        severity: severity,
        affected-systems: u0,
        description: description
      }
    )
    
    (map-set dependencies
      { dependency-name: dependency-name }
      (merge dep {
        current-version: version,
        total-versions: (+ (get total-versions dep) u1)
      })
    )
    
    (ok true)
  )
)

(define-public (record-breaking-incident
  (dependency-name (string-ascii 50))
  (from-version (string-ascii 20))
  (to-version (string-ascii 20))
  (impact-score uint)
  (downtime-duration uint)
  (affected-users uint)
  (severity uint)
)
  (let (
    (dep (unwrap! (map-get? dependencies { dependency-name: dependency-name }) ERR-DEPENDENCY-NOT-FOUND))
    (incident-id (+ (get breaking-change-count dep) u1))
  )
    (asserts! (and (>= impact-score u1) (<= impact-score u100)) ERR-INVALID-IMPACT-SCORE)
    (asserts! (and (>= severity u1) (<= severity u5)) ERR-INVALID-SEVERITY)
    
    (map-set breaking-incidents
      { dependency-name: dependency-name, incident-id: incident-id }
      {
        from-version: from-version,
        to-version: to-version,
        impact-score: impact-score,
        downtime-duration: downtime-duration,
        affected-users: affected-users,
        resolution-time: u0,
        timestamp: stacks-block-height,
        severity: severity
      }
    )
    
    (update-dependency-stats dependency-name impact-score)
    (var-set total-incidents (+ (var-get total-incidents) u1))
    
    (ok incident-id)
  )
)

(define-public (analyze-upgrade
  (dependency-name (string-ascii 50))
  (from-version (string-ascii 20))
  (to-version (string-ascii 20))
  (change-type (string-ascii 10))
)
  (let (
    (dep (unwrap! (map-get? dependencies { dependency-name: dependency-name }) ERR-DEPENDENCY-NOT-FOUND))
  )
    (let (
      (version-jump-score (calculate-version-jump-score change-type))
      (frequency-score (calculate-frequency-score 
        (get breaking-change-count dep)
        (get total-versions dep)
      ))
      (recency-score (if (> (get last-breaking-change dep) u0)
        (calculate-recency-score (get last-breaking-change dep) stacks-block-height)
        u0
      ))
      (total-risk-score (+ version-jump-score (+ frequency-score recency-score)))
    )
      (let (
        (risk-level (determine-risk-level total-risk-score))
        (recommendation (generate-recommendation total-risk-score change-type))
      )
        (map-set upgrade-assessments
          { dependency-name: dependency-name, from-version: from-version, to-version: to-version }
          {
            risk-score: total-risk-score,
            risk-level: risk-level,
            predicted-impact: (get avg-impact-score dep),
            recommendation: recommendation,
            assessed-at: stacks-block-height
          }
        )
        
        (var-set total-upgrades-analyzed (+ (var-get total-upgrades-analyzed) u1))
        
        (ok {
          risk-score: total-risk-score,
          risk-level: risk-level,
          recommendation: recommendation
        })
      )
    )
  )
)

(define-public (toggle-monitoring
  (dependency-name (string-ascii 50))
  (is-monitored bool)
)
  (let ((dep (unwrap! (map-get? dependencies { dependency-name: dependency-name }) ERR-DEPENDENCY-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get maintainer dep)) ERR-NOT-AUTHORIZED)
    
    (map-set dependencies
      { dependency-name: dependency-name }
      (merge dep { is-monitored: is-monitored })
    )
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-dependency-info (dependency-name (string-ascii 50)))
  (ok (unwrap! (map-get? dependencies { dependency-name: dependency-name }) ERR-DEPENDENCY-NOT-FOUND))
)

(define-read-only (get-version-info
  (dependency-name (string-ascii 50))
  (version (string-ascii 20))
)
  (ok (unwrap! 
    (map-get? version-history { dependency-name: dependency-name, version: version })
    ERR-INVALID-VERSION
  ))
)

(define-read-only (get-incident-details
  (dependency-name (string-ascii 50))
  (incident-id uint)
)
  (ok (unwrap! 
    (map-get? breaking-incidents { dependency-name: dependency-name, incident-id: incident-id })
    ERR-NO-INCIDENTS
  ))
)

(define-read-only (get-upgrade-assessment
  (dependency-name (string-ascii 50))
  (from-version (string-ascii 20))
  (to-version (string-ascii 20))
)
  (ok (unwrap! 
    (map-get? upgrade-assessments 
      { dependency-name: dependency-name, from-version: from-version, to-version: to-version })
    ERR-DEPENDENCY-NOT-FOUND
  ))
)

(define-read-only (get-global-stats)
  (ok {
    total-dependencies: (var-get total-dependencies),
    total-incidents: (var-get total-incidents),
    total-upgrades-analyzed: (var-get total-upgrades-analyzed)
  })
)

(define-read-only (calculate-quick-risk
  (breaking-count uint)
  (total-versions uint)
  (change-type (string-ascii 10))
)
  (let (
    (version-score (calculate-version-jump-score change-type))
    (frequency (calculate-frequency-score breaking-count total-versions))
    (total-score (+ version-score frequency))
  )
    (ok {
      risk-score: total-score,
      risk-level: (determine-risk-level total-score)
    })
  )
)

