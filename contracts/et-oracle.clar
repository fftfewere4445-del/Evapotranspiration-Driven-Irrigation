;; title: et-oracle
;; version: 1.0.0
;; summary: Daily ET estimates fused from weather and satellite
;; description: Oracle contract that manages evapotranspiration data submissions,
;;              aggregating measurements from weather stations and satellite sources
;;              to provide reliable ET estimates for irrigation decision-making.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_DATA (err u101))
(define-constant ERR_DATA_EXISTS (err u102))
(define-constant ERR_NO_DATA (err u103))
(define-constant ERR_INVALID_DATE (err u104))
(define-constant ERR_INVALID_SOURCE (err u105))
(define-constant MIN_ET_VALUE u0)
(define-constant MAX_ET_VALUE u1000)

;; Data source types
(define-constant SOURCE_WEATHER u1)
(define-constant SOURCE_SATELLITE u2)
(define-constant SOURCE_FUSED u3)

;; Data Variables
(define-data-var contract-active bool true)
(define-data-var total-submissions uint u0)
(define-data-var last-update-date uint u0)

;; Data Maps
;; Store ET data by date (format: YYYYMMDD)
(define-map et-data
  { date: uint }
  {
    et-value: uint,
    source-type: uint,
    submitter: principal,
    timestamp: uint,
    weather-contribution: uint,
    satellite-contribution: uint
  }
)

;; Track authorized oracle operators
(define-map authorized-oracles
  { operator: principal }
  { active: bool, submissions: uint }
)

;; Store historical data for trend analysis
(define-map date-range-stats
  { start-date: uint, end-date: uint }
  { avg-et: uint, min-et: uint, max-et: uint, data-points: uint }
)

;; Track data quality metrics
(define-map quality-metrics
  { date: uint }
  { confidence-score: uint, variance: uint, source-count: uint }
)

;; Authorization Functions
(define-public (add-oracle-operator (operator principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (map-set authorized-oracles
      { operator: operator }
      { active: true, submissions: u0 }
    ))
  )
)

(define-public (remove-oracle-operator (operator principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (map-set authorized-oracles
      { operator: operator }
      { active: false, submissions: u0 }
    ))
  )
)

(define-public (toggle-contract-status)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (var-set contract-active (not (var-get contract-active))))
  )
)

;; Core ET Data Submission Functions
(define-public (submit-et-data (date uint) (et-value uint) (source-type uint))
  (let
    (
      (operator-data (map-get? authorized-oracles { operator: tx-sender }))
    )
    (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
    (asserts! (is-some operator-data) ERR_UNAUTHORIZED)
    (asserts! (get active (unwrap-panic operator-data)) ERR_UNAUTHORIZED)
    (asserts! (validate-date date) ERR_INVALID_DATE)
    (asserts! (validate-et-value et-value) ERR_INVALID_DATA)
    (asserts! (validate-source-type source-type) ERR_INVALID_SOURCE)
    (asserts! (is-none (map-get? et-data { date: date })) ERR_DATA_EXISTS)
    
    (map-set et-data
      { date: date }
      {
        et-value: et-value,
        source-type: source-type,
        submitter: tx-sender,
        timestamp: stacks-block-height,
        weather-contribution: (if (is-eq source-type SOURCE_WEATHER) et-value u0),
        satellite-contribution: (if (is-eq source-type SOURCE_SATELLITE) et-value u0)
      }
    )
    
    (map-set authorized-oracles
      { operator: tx-sender }
      { active: true, submissions: (+ (get submissions (unwrap-panic operator-data)) u1) }
    )
    
    (var-set total-submissions (+ (var-get total-submissions) u1))
    (var-set last-update-date date)
    
    (ok true)
  )
)

(define-public (submit-fused-et-data 
  (date uint) 
  (et-value uint) 
  (weather-weight uint) 
  (satellite-weight uint))
  (let
    (
      (operator-data (map-get? authorized-oracles { operator: tx-sender }))
    )
    (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
    (asserts! (is-some operator-data) ERR_UNAUTHORIZED)
    (asserts! (get active (unwrap-panic operator-data)) ERR_UNAUTHORIZED)
    (asserts! (validate-date date) ERR_INVALID_DATE)
    (asserts! (validate-et-value et-value) ERR_INVALID_DATA)
    (asserts! (is-none (map-get? et-data { date: date })) ERR_DATA_EXISTS)
    
    (map-set et-data
      { date: date }
      {
        et-value: et-value,
        source-type: SOURCE_FUSED,
        submitter: tx-sender,
        timestamp: stacks-block-height,
        weather-contribution: weather-weight,
        satellite-contribution: satellite-weight
      }
    )
    
    (map-set quality-metrics
      { date: date }
      { confidence-score: u95, variance: u5, source-count: u2 }
    )
    
    (map-set authorized-oracles
      { operator: tx-sender }
      { active: true, submissions: (+ (get submissions (unwrap-panic operator-data)) u1) }
    )
    
    (var-set total-submissions (+ (var-get total-submissions) u1))
    (var-set last-update-date date)
    
    (ok true)
  )
)

(define-public (update-quality-metrics 
  (date uint) 
  (confidence uint) 
  (variance uint) 
  (sources uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? et-data { date: date })) ERR_NO_DATA)
    
    (ok (map-set quality-metrics
      { date: date }
      { confidence-score: confidence, variance: variance, source-count: sources }
    ))
  )
)

;; Read-Only Functions
(define-read-only (get-et-data (date uint))
  (map-get? et-data { date: date })
)

(define-read-only (get-latest-et)
  (map-get? et-data { date: (var-get last-update-date) })
)

(define-read-only (is-oracle-authorized (operator principal))
  (match (map-get? authorized-oracles { operator: operator })
    oracle-data (get active oracle-data)
    false
  )
)

(define-read-only (get-oracle-stats (operator principal))
  (map-get? authorized-oracles { operator: operator })
)

(define-read-only (get-contract-stats)
  (ok {
    total-submissions: (var-get total-submissions),
    last-update: (var-get last-update-date),
    is-active: (var-get contract-active)
  })
)

(define-read-only (get-quality-metrics (date uint))
  (map-get? quality-metrics { date: date })
)

(define-read-only (is-contract-active)
  (var-get contract-active)
)

;; Private Helper Functions
(define-private (validate-date (date uint))
  (and (> date u20200101) (< date u21000101))
)

(define-private (validate-et-value (value uint))
  (and (>= value MIN_ET_VALUE) (<= value MAX_ET_VALUE))
)

(define-private (validate-source-type (source uint))
  (or (is-eq source SOURCE_WEATHER)
      (or (is-eq source SOURCE_SATELLITE)
          (is-eq source SOURCE_FUSED)))
)

;; Initialize contract owner as authorized oracle
(map-set authorized-oracles
  { operator: CONTRACT_OWNER }
  { active: true, submissions: u0 }
)

