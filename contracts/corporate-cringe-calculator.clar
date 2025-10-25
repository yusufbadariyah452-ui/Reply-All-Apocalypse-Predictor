;; Corporate Cringe Calculator
;; A smart contract to measure and quantify the embarrassment levels of accidental company-wide email sends

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-input (err u101))
(define-constant err-incident-not-found (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-unauthorized (err u104))

;; Cringe level thresholds
(define-constant low-cringe-threshold u30)
(define-constant medium-cringe-threshold u60)
(define-constant high-cringe-threshold u85)

;; Data Variables
(define-data-var incident-counter uint u0)
(define-data-var total-cringe-score uint u0)
(define-data-var contract-enabled bool true)

;; Data Maps
(define-map incidents
  { incident-id: uint }
  {
    reporter: principal,
    recipient-count: uint,
    content-length: uint,
    contains-attachments: bool,
    reply-all-chain-length: uint,
    cringe-score: uint,
    timestamp: uint,
    severity-level: (string-ascii 20)
  }
)

(define-map user-incident-count
  { user: principal }
  { count: uint }
)

(define-map cringe-factors
  { factor-name: (string-ascii 30) }
  { weight: uint, enabled: bool }
)

;; Initialize cringe factors with weights
(map-set cringe-factors { factor-name: "recipient-multiplier" } { weight: u5, enabled: true })
(map-set cringe-factors { factor-name: "attachment-penalty" } { weight: u15, enabled: true })
(map-set cringe-factors { factor-name: "chain-length-multiplier" } { weight: u3, enabled: true })
(map-set cringe-factors { factor-name: "content-sensitivity" } { weight: u10, enabled: true })

;; Private Functions

(define-private (calculate-recipient-score (recipient-count uint))
  (let
    (
      (factor (default-to { weight: u5, enabled: true } 
                (map-get? cringe-factors { factor-name: "recipient-multiplier" })))
    )
    (if (get enabled factor)
      (* recipient-count (get weight factor))
      u0
    )
  )
)

(define-private (calculate-attachment-penalty (has-attachments bool))
  (let
    (
      (factor (default-to { weight: u15, enabled: true } 
                (map-get? cringe-factors { factor-name: "attachment-penalty" })))
    )
    (if (and (get enabled factor) has-attachments)
      (get weight factor)
      u0
    )
  )
)

(define-private (calculate-chain-score (chain-length uint))
  (let
    (
      (factor (default-to { weight: u3, enabled: true } 
                (map-get? cringe-factors { factor-name: "chain-length-multiplier" })))
    )
    (if (get enabled factor)
      (* chain-length (get weight factor))
      u0
    )
  )
)

(define-private (calculate-content-score (content-length uint))
  (let
    (
      (factor (default-to { weight: u10, enabled: true } 
                (map-get? cringe-factors { factor-name: "content-sensitivity" })))
      (normalized-length (/ content-length u100))
    )
    (if (get enabled factor)
      (/ (* normalized-length (get weight factor)) u2)
      u0
    )
  )
)

(define-private (determine-severity (score uint))
  (if (< score low-cringe-threshold)
    "low"
    (if (< score medium-cringe-threshold)
      "medium"
      (if (< score high-cringe-threshold)
        "high"
        "critical"
      )
    )
  )
)

;; Read-only Functions

(define-read-only (get-incident (incident-id uint))
  (ok (map-get? incidents { incident-id: incident-id }))
)

(define-read-only (get-user-incident-count (user principal))
  (default-to { count: u0 } (map-get? user-incident-count { user: user }))
)

(define-read-only (get-total-incidents)
  (ok (var-get incident-counter))
)

(define-read-only (get-average-cringe-score)
  (let
    (
      (total-incidents (var-get incident-counter))
      (total-score (var-get total-cringe-score))
    )
    (if (> total-incidents u0)
      (ok (/ total-score total-incidents))
      (ok u0)
    )
  )
)

(define-read-only (get-cringe-factor (factor-name (string-ascii 30)))
  (ok (map-get? cringe-factors { factor-name: factor-name }))
)

(define-read-only (is-contract-enabled)
  (ok (var-get contract-enabled))
)

;; Public Functions

(define-public (report-incident 
    (recipient-count uint)
    (content-length uint)
    (has-attachments bool)
    (chain-length uint)
  )
  (let
    (
      (incident-id (+ (var-get incident-counter) u1))
      (recipient-score (calculate-recipient-score recipient-count))
      (attachment-score (calculate-attachment-penalty has-attachments))
      (chain-score (calculate-chain-score chain-length))
      (content-score (calculate-content-score content-length))
      (total-score (+ (+ recipient-score attachment-score) (+ chain-score content-score)))
      (severity (determine-severity total-score))
      (user-count (get count (get-user-incident-count tx-sender)))
    )
    (asserts! (var-get contract-enabled) err-unauthorized)
    (asserts! (> recipient-count u0) err-invalid-input)
    (asserts! (> content-length u0) err-invalid-input)
    
    (map-set incidents
      { incident-id: incident-id }
      {
        reporter: tx-sender,
        recipient-count: recipient-count,
        content-length: content-length,
        contains-attachments: has-attachments,
        reply-all-chain-length: chain-length,
        cringe-score: total-score,
        timestamp: stacks-block-height,
        severity-level: severity
      }
    )
    
    (map-set user-incident-count
      { user: tx-sender }
      { count: (+ user-count u1) }
    )
    
    (var-set incident-counter incident-id)
    (var-set total-cringe-score (+ (var-get total-cringe-score) total-score))
    
    (ok { incident-id: incident-id, cringe-score: total-score, severity: severity })
  )
)

(define-public (update-cringe-factor 
    (factor-name (string-ascii 30))
    (new-weight uint)
    (enabled bool)
  )
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-weight u100) err-invalid-input)
    
    (ok (map-set cringe-factors
      { factor-name: factor-name }
      { weight: new-weight, enabled: enabled }
    ))
  )
)

(define-public (toggle-contract (enabled bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-enabled enabled)
    (ok enabled)
  )
)

(define-public (calculate-predicted-score
    (recipient-count uint)
    (content-length uint)
    (has-attachments bool)
    (chain-length uint)
  )
  (let
    (
      (recipient-score (calculate-recipient-score recipient-count))
      (attachment-score (calculate-attachment-penalty has-attachments))
      (chain-score (calculate-chain-score chain-length))
      (content-score (calculate-content-score content-length))
      (total-score (+ (+ recipient-score attachment-score) (+ chain-score content-score)))
      (severity (determine-severity total-score))
    )
    (ok { predicted-score: total-score, severity: severity })
  )
)

;; title: corporate-cringe-calculator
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

