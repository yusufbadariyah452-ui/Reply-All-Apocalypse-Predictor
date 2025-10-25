;; Unsubscribe Plea Generator
;; Auto-crafts desperate "please remove me" follow-up messages when damage control is needed

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-input (err u201))
(define-constant err-plea-not-found (err u202))
(define-constant err-template-not-found (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-max-pleas-reached (err u205))

;; Urgency levels
(define-constant urgency-low u1)
(define-constant urgency-medium u2)
(define-constant urgency-high u3)
(define-constant urgency-critical u4)

;; Maximum pleas per user
(define-constant max-pleas-per-user u50)

;; Data Variables
(define-data-var plea-counter uint u0)
(define-data-var template-counter uint u0)
(define-data-var total-successful-pleas uint u0)
(define-data-var contract-active bool true)

;; Data Maps
(define-map pleas
  { plea-id: uint }
  {
    requester: principal,
    urgency-level: uint,
    template-used: uint,
    recipient-count: uint,
    generated-at: uint,
    is-successful: bool,
    follow-up-count: uint
  }
)

(define-map plea-templates
  { template-id: uint }
  {
    urgency-level: uint,
    formality-score: uint,
    desperation-level: uint,
    apology-intensity: uint,
    template-text: (string-ascii 200),
    enabled: bool,
    usage-count: uint
  }
)

(define-map user-plea-stats
  { user: principal }
  {
    total-pleas: uint,
    successful-pleas: uint,
    last-plea-block: uint
  }
)

(define-map plea-effectiveness
  { urgency: uint }
  { success-rate: uint, total-attempts: uint }
)

;; Initialize default templates
(map-set plea-templates
  { template-id: u1 }
  {
    urgency-level: urgency-low,
    formality-score: u80,
    desperation-level: u20,
    apology-intensity: u30,
    template-text: "Please kindly remove me from this thread. Thank you for your understanding.",
    enabled: true,
    usage-count: u0
  }
)

(map-set plea-templates
  { template-id: u2 }
  {
    urgency-level: urgency-medium,
    formality-score: u60,
    desperation-level: u50,
    apology-intensity: u60,
    template-text: "I apologize for adding to this thread. Could you please remove me? I was included by mistake.",
    enabled: true,
    usage-count: u0
  }
)

(map-set plea-templates
  { template-id: u3 }
  {
    urgency-level: urgency-high,
    formality-score: u40,
    desperation-level: u75,
    apology-intensity: u85,
    template-text: "URGENT: Please remove me immediately! I should not be on this distribution. Sincere apologies!",
    enabled: true,
    usage-count: u0
  }
)

(map-set plea-templates
  { template-id: u4 }
  {
    urgency-level: urgency-critical,
    formality-score: u20,
    desperation-level: u95,
    apology-intensity: u100,
    template-text: "CRITICAL ERROR! PLEASE REMOVE ME NOW! This was sent to the entire company by accident. I am deeply sorry and this will never happen again!",
    enabled: true,
    usage-count: u0
  }
)

(var-set template-counter u4)

;; Initialize effectiveness tracking
(map-set plea-effectiveness { urgency: urgency-low } { success-rate: u70, total-attempts: u0 })
(map-set plea-effectiveness { urgency: urgency-medium } { success-rate: u65, total-attempts: u0 })
(map-set plea-effectiveness { urgency: urgency-high } { success-rate: u55, total-attempts: u0 })
(map-set plea-effectiveness { urgency: urgency-critical } { success-rate: u45, total-attempts: u0 })

;; Private Functions

(define-private (select-template-by-urgency (urgency uint))
  (if (is-eq urgency urgency-critical)
    u4
    (if (is-eq urgency urgency-high)
      u3
      (if (is-eq urgency urgency-medium)
        u2
        u1
      )
    )
  )
)

(define-private (calculate-desperation-multiplier (recipient-count uint))
  (if (>= recipient-count u100)
    u3
    (if (>= recipient-count u50)
      u2
      u1
    )
  )
)

;; Read-only Functions

(define-read-only (get-plea (plea-id uint))
  (ok (map-get? pleas { plea-id: plea-id }))
)

(define-read-only (get-template (template-id uint))
  (ok (map-get? plea-templates { template-id: template-id }))
)

(define-read-only (get-user-stats (user principal))
  (ok (default-to 
    { total-pleas: u0, successful-pleas: u0, last-plea-block: u0 }
    (map-get? user-plea-stats { user: user })
  ))
)

(define-read-only (get-total-pleas)
  (ok (var-get plea-counter))
)

(define-read-only (get-success-rate)
  (let
    (
      (total (var-get plea-counter))
      (successful (var-get total-successful-pleas))
    )
    (if (> total u0)
      (ok (/ (* successful u100) total))
      (ok u0)
    )
  )
)

(define-read-only (get-urgency-effectiveness (urgency uint))
  (ok (map-get? plea-effectiveness { urgency: urgency }))
)

(define-read-only (is-contract-active)
  (ok (var-get contract-active))
)

;; Public Functions

(define-public (generate-plea
    (urgency uint)
    (recipient-count uint)
  )
  (let
    (
      (plea-id (+ (var-get plea-counter) u1))
      (template-id (select-template-by-urgency urgency))
      (user-stats (default-to 
        { total-pleas: u0, successful-pleas: u0, last-plea-block: u0 }
        (map-get? user-plea-stats { user: tx-sender })
      ))
      (current-template (unwrap! (map-get? plea-templates { template-id: template-id }) err-template-not-found))
    )
    (asserts! (var-get contract-active) err-unauthorized)
    (asserts! (and (>= urgency urgency-low) (<= urgency urgency-critical)) err-invalid-input)
    (asserts! (> recipient-count u0) err-invalid-input)
    (asserts! (< (get total-pleas user-stats) max-pleas-per-user) err-max-pleas-reached)
    
    ;; Update plea record
    (map-set pleas
      { plea-id: plea-id }
      {
        requester: tx-sender,
        urgency-level: urgency,
        template-used: template-id,
        recipient-count: recipient-count,
        generated-at: stacks-block-height,
        is-successful: false,
        follow-up-count: u0
      }
    )
    
    ;; Update template usage
    (map-set plea-templates
      { template-id: template-id }
      (merge current-template { usage-count: (+ (get usage-count current-template) u1) })
    )
    
    ;; Update user stats
    (map-set user-plea-stats
      { user: tx-sender }
      {
        total-pleas: (+ (get total-pleas user-stats) u1),
        successful-pleas: (get successful-pleas user-stats),
        last-plea-block: stacks-block-height
      }
    )
    
    (var-set plea-counter plea-id)
    
    (ok { 
      plea-id: plea-id, 
      template-id: template-id,
      template-text: (get template-text current-template),
      urgency: urgency
    })
  )
)

(define-public (mark-plea-successful (plea-id uint))
  (let
    (
      (plea (unwrap! (map-get? pleas { plea-id: plea-id }) err-plea-not-found))
      (user-stats (default-to 
        { total-pleas: u0, successful-pleas: u0, last-plea-block: u0 }
        (map-get? user-plea-stats { user: (get requester plea) })
      ))
    )
    (asserts! (is-eq tx-sender (get requester plea)) err-unauthorized)
    (asserts! (not (get is-successful plea)) err-invalid-input)
    
    (map-set pleas
      { plea-id: plea-id }
      (merge plea { is-successful: true })
    )
    
    (map-set user-plea-stats
      { user: tx-sender }
      (merge user-stats { successful-pleas: (+ (get successful-pleas user-stats) u1) })
    )
    
    (var-set total-successful-pleas (+ (var-get total-successful-pleas) u1))
    
    (ok true)
  )
)

(define-public (add-custom-template
    (urgency uint)
    (formality uint)
    (desperation uint)
    (apology uint)
    (text (string-ascii 200))
  )
  (let
    (
      (new-template-id (+ (var-get template-counter) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= urgency urgency-low) (<= urgency urgency-critical)) err-invalid-input)
    (asserts! (and (<= formality u100) (<= desperation u100) (<= apology u100)) err-invalid-input)
    
    (map-set plea-templates
      { template-id: new-template-id }
      {
        urgency-level: urgency,
        formality-score: formality,
        desperation-level: desperation,
        apology-intensity: apology,
        template-text: text,
        enabled: true,
        usage-count: u0
      }
    )
    
    (var-set template-counter new-template-id)
    (ok new-template-id)
  )
)

(define-public (toggle-contract (active bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-active active)
    (ok active)
  )
)

(define-public (record-follow-up (plea-id uint))
  (let
    (
      (plea (unwrap! (map-get? pleas { plea-id: plea-id }) err-plea-not-found))
    )
    (asserts! (is-eq tx-sender (get requester plea)) err-unauthorized)
    
    (ok (map-set pleas
      { plea-id: plea-id }
      (merge plea { follow-up-count: (+ (get follow-up-count plea) u1) })
    ))
  )
)

;; title: unsubscribe-plea-generator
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

