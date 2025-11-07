;; title: policy-vault
;; version: 1.0.0
;; summary: On-chain policies that authorize automated valve actions
;; description: Manages irrigation policies and valve control authorizations based on
;;              ET thresholds and environmental conditions. Provides automated decision
;;              logic for valve operations while maintaining audit trails.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_INVALID_POLICY (err u201))
(define-constant ERR_POLICY_EXISTS (err u202))
(define-constant ERR_NO_POLICY (err u203))
(define-constant ERR_INVALID_THRESHOLD (err u204))
(define-constant ERR_INVALID_ZONE (err u205))
(define-constant ERR_POLICY_INACTIVE (err u206))
(define-constant ERR_VALVE_LOCKED (err u207))
(define-constant ERR_COOLDOWN_ACTIVE (err u208))

;; Policy action types
(define-constant ACTION_OPEN u1)
(define-constant ACTION_CLOSE u2)
(define-constant ACTION_PARTIAL u3)

;; Threshold constants
(define-constant MIN_THRESHOLD u0)
(define-constant MAX_THRESHOLD u1000)
(define-constant DEFAULT_COOLDOWN u144) ;; ~24 hours in blocks

;; Data Variables
(define-data-var contract-active bool true)
(define-data-var total-policies uint u0)
(define-data-var total-authorizations uint u0)
(define-data-var emergency-shutdown bool false)

;; Data Maps
;; Store irrigation policies by zone
(define-map irrigation-policies
  { zone-id: (string-ascii 50) }
  {
    min-threshold: uint,
    max-threshold: uint,
    action-type: uint,
    active: bool,
    administrator: principal,
    created-at: uint,
    last-updated: uint
  }
)

;; Track authorized administrators for policy management
(define-map policy-administrators
  { admin: principal }
  { authorized: bool, policies-managed: uint }
)

;; Record valve action authorizations
(define-map valve-authorizations
  { zone-id: (string-ascii 50), action-id: uint }
  {
    action-type: uint,
    et-value: uint,
    authorized-at: uint,
    authorized-by: principal,
    executed: bool,
    executed-at: uint
  }
)

;; Track valve states and locks
(define-map valve-states
  { zone-id: (string-ascii 50) }
  {
    is-open: bool,
    last-action: uint,
    cooldown-until: uint,
    locked: bool,
    lock-reason: (string-ascii 100)
  }
)

;; Store execution history for audit trail
(define-map execution-history
  { zone-id: (string-ascii 50), block-height: uint }
  {
    action-type: uint,
    et-trigger: uint,
    executor: principal,
    duration: uint
  }
)

;; Track policy performance metrics
(define-map policy-metrics
  { zone-id: (string-ascii 50) }
  {
    total-activations: uint,
    total-runtime: uint,
    water-saved: uint,
    efficiency-score: uint
  }
)

;; Authorization Functions
(define-public (add-administrator (admin principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (map-set policy-administrators
      { admin: admin }
      { authorized: true, policies-managed: u0 }
    ))
  )
)

(define-public (remove-administrator (admin principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (map-set policy-administrators
      { admin: admin }
      { authorized: false, policies-managed: u0 }
    ))
  )
)

(define-public (toggle-emergency-shutdown)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (var-set emergency-shutdown (not (var-get emergency-shutdown))))
  )
)

;; Policy Management Functions
(define-public (create-policy 
  (zone-id (string-ascii 50)) 
  (min-thresh uint) 
  (max-thresh uint) 
  (action uint))
  (let
    (
      (admin-data (map-get? policy-administrators { admin: tx-sender }))
    )
    (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
    (asserts! (not (var-get emergency-shutdown)) ERR_UNAUTHORIZED)
    (asserts! (or (is-eq tx-sender CONTRACT_OWNER)
                  (and (is-some admin-data)
                       (get authorized (unwrap-panic admin-data)))) ERR_UNAUTHORIZED)
    (asserts! (validate-thresholds min-thresh max-thresh) ERR_INVALID_THRESHOLD)
    (asserts! (validate-action-type action) ERR_INVALID_POLICY)
    (asserts! (is-none (map-get? irrigation-policies { zone-id: zone-id })) ERR_POLICY_EXISTS)
    
    (map-set irrigation-policies
      { zone-id: zone-id }
      {
        min-threshold: min-thresh,
        max-threshold: max-thresh,
        action-type: action,
        active: true,
        administrator: tx-sender,
        created-at: stacks-block-height,
        last-updated: stacks-block-height
      }
    )
    
    (map-set valve-states
      { zone-id: zone-id }
      {
        is-open: false,
        last-action: u0,
        cooldown-until: u0,
        locked: false,
        lock-reason: ""
      }
    )
    
    (map-set policy-metrics
      { zone-id: zone-id }
      { total-activations: u0, total-runtime: u0, water-saved: u0, efficiency-score: u100 }
    )
    
    (if (is-some admin-data)
      (map-set policy-administrators
        { admin: tx-sender }
        { authorized: true, policies-managed: (+ (get policies-managed (unwrap-panic admin-data)) u1) }
      )
      true
    )
    
    (var-set total-policies (+ (var-get total-policies) u1))
    (ok true)
  )
)

(define-public (update-policy 
  (zone-id (string-ascii 50)) 
  (min-thresh uint) 
  (max-thresh uint) 
  (action uint))
  (let
    (
      (policy (unwrap! (map-get? irrigation-policies { zone-id: zone-id }) ERR_NO_POLICY))
    )
    (asserts! (or (is-eq tx-sender CONTRACT_OWNER)
                  (is-eq tx-sender (get administrator policy))) ERR_UNAUTHORIZED)
    (asserts! (validate-thresholds min-thresh max-thresh) ERR_INVALID_THRESHOLD)
    (asserts! (validate-action-type action) ERR_INVALID_POLICY)
    
    (ok (map-set irrigation-policies
      { zone-id: zone-id }
      (merge policy {
        min-threshold: min-thresh,
        max-threshold: max-thresh,
        action-type: action,
        last-updated: stacks-block-height
      })
    ))
  )
)

(define-public (toggle-policy-status (zone-id (string-ascii 50)))
  (let
    (
      (policy (unwrap! (map-get? irrigation-policies { zone-id: zone-id }) ERR_NO_POLICY))
    )
    (asserts! (or (is-eq tx-sender CONTRACT_OWNER)
                  (is-eq tx-sender (get administrator policy))) ERR_UNAUTHORIZED)
    
    (ok (map-set irrigation-policies
      { zone-id: zone-id }
      (merge policy { active: (not (get active policy)) })
    ))
  )
)

;; Valve Authorization Functions
(define-public (check-authorization (zone-id (string-ascii 50)) (et-value uint))
  (let
    (
      (policy (unwrap! (map-get? irrigation-policies { zone-id: zone-id }) ERR_NO_POLICY))
      (valve-state (unwrap! (map-get? valve-states { zone-id: zone-id }) ERR_INVALID_ZONE))
    )
    (asserts! (get active policy) ERR_POLICY_INACTIVE)
    (asserts! (not (get locked valve-state)) ERR_VALVE_LOCKED)
    (asserts! (not (var-get emergency-shutdown)) ERR_UNAUTHORIZED)
    (asserts! (>= stacks-block-height (get cooldown-until valve-state)) ERR_COOLDOWN_ACTIVE)
    
    (let
      (
        (should-irrigate (and (>= et-value (get min-threshold policy))
                             (<= et-value (get max-threshold policy))))
      )
      (ok {
        authorized: should-irrigate,
        action-type: (get action-type policy),
        et-value: et-value,
        zone-id: zone-id
      })
    )
  )
)

(define-public (authorize-valve-action 
  (zone-id (string-ascii 50)) 
  (et-value uint) 
  (action uint))
  (let
    (
      (policy (unwrap! (map-get? irrigation-policies { zone-id: zone-id }) ERR_NO_POLICY))
      (valve-state (unwrap! (map-get? valve-states { zone-id: zone-id }) ERR_INVALID_ZONE))
      (action-id (var-get total-authorizations))
    )
    (asserts! (get active policy) ERR_POLICY_INACTIVE)
    (asserts! (not (get locked valve-state)) ERR_VALVE_LOCKED)
    (asserts! (not (var-get emergency-shutdown)) ERR_UNAUTHORIZED)
    (asserts! (>= stacks-block-height (get cooldown-until valve-state)) ERR_COOLDOWN_ACTIVE)
    (asserts! (is-eq action (get action-type policy)) ERR_INVALID_POLICY)
    
    (map-set valve-authorizations
      { zone-id: zone-id, action-id: action-id }
      {
        action-type: action,
        et-value: et-value,
        authorized-at: stacks-block-height,
        authorized-by: tx-sender,
        executed: false,
        executed-at: u0
      }
    )
    
    (var-set total-authorizations (+ action-id u1))
    (ok action-id)
  )
)

(define-public (execute-valve-action 
  (zone-id (string-ascii 50)) 
  (action-id uint) 
  (duration uint))
  (let
    (
      (authorization (unwrap! (map-get? valve-authorizations 
                                { zone-id: zone-id, action-id: action-id }) ERR_NO_POLICY))
      (valve-state (unwrap! (map-get? valve-states { zone-id: zone-id }) ERR_INVALID_ZONE))
      (metrics (unwrap! (map-get? policy-metrics { zone-id: zone-id }) ERR_NO_POLICY))
    )
    (asserts! (not (get executed authorization)) ERR_POLICY_INACTIVE)
    (asserts! (not (var-get emergency-shutdown)) ERR_UNAUTHORIZED)
    
    (map-set valve-authorizations
      { zone-id: zone-id, action-id: action-id }
      (merge authorization { executed: true, executed-at: stacks-block-height })
    )
    
    (map-set valve-states
      { zone-id: zone-id }
      (merge valve-state {
        is-open: (is-eq (get action-type authorization) ACTION_OPEN),
        last-action: stacks-block-height,
        cooldown-until: (+ stacks-block-height DEFAULT_COOLDOWN)
      })
    )
    
    (map-set execution-history
      { zone-id: zone-id, block-height: stacks-block-height }
      {
        action-type: (get action-type authorization),
        et-trigger: (get et-value authorization),
        executor: tx-sender,
        duration: duration
      }
    )
    
    (map-set policy-metrics
      { zone-id: zone-id }
      (merge metrics {
        total-activations: (+ (get total-activations metrics) u1),
        total-runtime: (+ (get total-runtime metrics) duration)
      })
    )
    
    (ok true)
  )
)

(define-public (lock-valve (zone-id (string-ascii 50)) (reason (string-ascii 100)))
  (let
    (
      (valve-state (unwrap! (map-get? valve-states { zone-id: zone-id }) ERR_INVALID_ZONE))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    
    (ok (map-set valve-states
      { zone-id: zone-id }
      (merge valve-state { locked: true, lock-reason: reason })
    ))
  )
)

(define-public (unlock-valve (zone-id (string-ascii 50)))
  (let
    (
      (valve-state (unwrap! (map-get? valve-states { zone-id: zone-id }) ERR_INVALID_ZONE))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    
    (ok (map-set valve-states
      { zone-id: zone-id }
      (merge valve-state { locked: false, lock-reason: "" })
    ))
  )
)

;; Read-Only Functions
(define-read-only (get-policy (zone-id (string-ascii 50)))
  (map-get? irrigation-policies { zone-id: zone-id })
)

(define-read-only (get-valve-state (zone-id (string-ascii 50)))
  (map-get? valve-states { zone-id: zone-id })
)

(define-read-only (get-authorization 
  (zone-id (string-ascii 50)) 
  (action-id uint))
  (map-get? valve-authorizations { zone-id: zone-id, action-id: action-id })
)

(define-read-only (get-policy-metrics (zone-id (string-ascii 50)))
  (map-get? policy-metrics { zone-id: zone-id })
)

(define-read-only (get-execution-record 
  (zone-id (string-ascii 50)) 
  (block uint))
  (map-get? execution-history { zone-id: zone-id, block-height: block })
)

(define-read-only (is-administrator (admin principal))
  (match (map-get? policy-administrators { admin: admin })
    admin-data (get authorized admin-data)
    false
  )
)

(define-read-only (get-contract-stats)
  (ok {
    total-policies: (var-get total-policies),
    total-authorizations: (var-get total-authorizations),
    is-active: (var-get contract-active),
    emergency-mode: (var-get emergency-shutdown)
  })
)

;; Private Helper Functions
(define-private (validate-thresholds (min-val uint) (max-val uint))
  (and (>= min-val MIN_THRESHOLD)
       (<= max-val MAX_THRESHOLD)
       (<= min-val max-val))
)

(define-private (validate-action-type (action uint))
  (or (is-eq action ACTION_OPEN)
      (or (is-eq action ACTION_CLOSE)
          (is-eq action ACTION_PARTIAL)))
)

;; Initialize contract owner as administrator
(map-set policy-administrators
  { admin: CONTRACT_OWNER }
  { authorized: true, policies-managed: u0 }
)

