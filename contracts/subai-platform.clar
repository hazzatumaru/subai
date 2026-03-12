;; SubAI Platform - On-Chain Model Subscription Platform
;; Pay-per-inference AI model usage with subscription tiers
;; Author: SubAI Team
;; Version: 1.0.0

;; =============================================================================
;; CONSTANTS
;; =============================================================================

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_MODEL_NOT_FOUND (err u101))
(define-constant ERR_INSUFFICIENT_FUNDS (err u102))
(define-constant ERR_SUBSCRIPTION_EXPIRED (err u103))
(define-constant ERR_INVALID_TIER (err u104))
(define-constant ERR_MODEL_ALREADY_EXISTS (err u105))
(define-constant ERR_INVALID_PARAMETERS (err u106))
(define-constant ERR_USER_NOT_FOUND (err u107))
(define-constant ERR_INFERENCE_LIMIT_EXCEEDED (err u108))
(define-constant ERR_MODEL_INACTIVE (err u109))
(define-constant ERR_INSUFFICIENT_BALANCE (err u110))

;; Subscription tiers
(define-constant TIER_BASIC u1)
(define-constant TIER_PREMIUM u2)
(define-constant TIER_ENTERPRISE u3)

;; Model types
(define-constant MODEL_TEXT u1)
(define-constant MODEL_IMAGE u2)
(define-constant MODEL_AUDIO u3)
(define-constant MODEL_VIDEO u4)

;; Platform fee (2%)
(define-constant PLATFORM_FEE_PERCENTAGE u200)
(define-constant FEE_DENOMINATOR u10000)

;; Time constants (in blocks)
(define-constant BLOCKS_PER_DAY u144)
(define-constant BLOCKS_PER_MONTH (* BLOCKS_PER_DAY u30))

;; =============================================================================
;; DATA VARIABLES
;; =============================================================================

(define-data-var total-models uint u0)
(define-data-var total-users uint u0)
(define-data-var total-inferences uint u0)
(define-data-var platform-revenue uint u0)
(define-data-var contract-paused bool false)

;; =============================================================================
;; DATA MAPS
;; =============================================================================

;; Model information
(define-map models
  { model-id: uint }
  {
    owner: principal,
    name: (string-ascii 64),
    description: (string-ascii 256),
    model-type: uint,
    price-per-inference: uint,
    total-inferences: uint,
    revenue-earned: uint,
    is-active: bool,
    created-at: uint
  }
)

;; User profiles and balances
(define-map user-profiles
  { user: principal }
  {
    subscription-tier: uint,
    subscription-expires: uint,
    total-spent: uint,
    total-inferences: uint,
    account-balance: uint,
    joined-at: uint
  }
)

;; User subscription benefits per tier
(define-map subscription-benefits
  { tier: uint }
  {
    monthly-inferences: uint,
    discount-percentage: uint,
    priority-access: bool
  }
)

;; Track monthly usage per user
(define-map monthly-usage
  { user: principal, month: uint }
  {
    inferences-used: uint,
    amount-spent: uint
  }
)

;; Inference history
(define-map inference-logs
  { inference-id: uint }
  {
    user: principal,
    model-id: uint,
    cost: uint,
    timestamp: uint,
    input-hash: (buff 32)
  }
)

;; Model access permissions
(define-map model-access
  { model-id: uint, user: principal }
  {
    granted: bool,
    granted-at: uint
  }
)

;; =============================================================================
;; INITIALIZATION
;; =============================================================================

;; Initialize subscription tiers
(map-set subscription-benefits { tier: TIER_BASIC }
  { monthly-inferences: u100, discount-percentage: u0, priority-access: false })

(map-set subscription-benefits { tier: TIER_PREMIUM }
  { monthly-inferences: u1000, discount-percentage: u1000, priority-access: true })

(map-set subscription-benefits { tier: TIER_ENTERPRISE }
  { monthly-inferences: u10000, discount-percentage: u2000, priority-access: true })

;; =============================================================================
;; PRIVATE FUNCTIONS
;; =============================================================================

(define-private (get-current-month)
  (/ stacks-block-height BLOCKS_PER_MONTH)
)

(define-private (calculate-discounted-price (base-price uint) (tier uint))
  (let (
    (benefits (unwrap-panic (map-get? subscription-benefits { tier: tier })))
    (discount (get discount-percentage benefits))
  )
    (- base-price (/ (* base-price discount) FEE_DENOMINATOR))
  )
)

(define-private (calculate-platform-fee (amount uint))
  (/ (* amount PLATFORM_FEE_PERCENTAGE) FEE_DENOMINATOR)
)

(define-private (is-subscription-active (user principal))
  (match (map-get? user-profiles { user: user })
    profile (> (get subscription-expires profile) stacks-block-height)
    false
  )
)

(define-private (increment-model-counter)
  (var-set total-models (+ (var-get total-models) u1))
)

(define-private (increment-user-counter)
  (var-set total-users (+ (var-get total-users) u1))
)

(define-private (increment-inference-counter)
  (var-set total-inferences (+ (var-get total-inferences) u1))
)

;; =============================================================================
;; PUBLIC FUNCTIONS - USER MANAGEMENT
;; =============================================================================

(define-public (register-user)
  (let (
    (user tx-sender)
    (existing (map-get? user-profiles { user: user }))
  )
    (asserts! (is-none existing) ERR_USER_NOT_FOUND)
    (map-set user-profiles { user: user }
      {
        subscription-tier: TIER_BASIC,
        subscription-expires: (+ stacks-block-height BLOCKS_PER_MONTH),
        total-spent: u0,
        total-inferences: u0,
        account-balance: u0,
        joined-at: stacks-block-height
      }
    )
    (increment-user-counter)
    (ok true)
  )
)

(define-public (upgrade-subscription (tier uint) (duration-months uint))
  (let (
    (user tx-sender)
    (profile (unwrap! (map-get? user-profiles { user: user }) ERR_USER_NOT_FOUND))
    (tier-cost (get-subscription-cost tier duration-months))
    (user-balance (get account-balance profile))
  )
    (asserts! (and (>= tier TIER_BASIC) (<= tier TIER_ENTERPRISE)) ERR_INVALID_TIER)
    (asserts! (>= user-balance tier-cost) ERR_INSUFFICIENT_FUNDS)
    
    (map-set user-profiles { user: user }
      (merge profile {
        subscription-tier: tier,
        subscription-expires: (+ stacks-block-height (* duration-months BLOCKS_PER_MONTH)),
        account-balance: (- user-balance tier-cost)
      })
    )
    (var-set platform-revenue (+ (var-get platform-revenue) tier-cost))
    (ok true)
  )
)

(define-public (deposit-funds (amount uint))
  (let (
    (user tx-sender)
    (profile (unwrap! (map-get? user-profiles { user: user }) ERR_USER_NOT_FOUND))
  )
    (try! (stx-transfer? amount user (as-contract tx-sender)))
    (map-set user-profiles { user: user }
      (merge profile {
        account-balance: (+ (get account-balance profile) amount)
      })
    )
    (ok amount)
  )
)

(define-public (withdraw-funds (amount uint))
  (let (
    (user tx-sender)
    (profile (unwrap! (map-get? user-profiles { user: user }) ERR_USER_NOT_FOUND))
    (balance (get account-balance profile))
  )
    (asserts! (>= balance amount) ERR_INSUFFICIENT_BALANCE)
    (try! (as-contract (stx-transfer? amount tx-sender user)))
    (map-set user-profiles { user: user }
      (merge profile {
        account-balance: (- balance amount)
      })
    )
    (ok amount)
  )
)

;; =============================================================================
;; PUBLIC FUNCTIONS - MODEL MANAGEMENT
;; =============================================================================

(define-public (register-model (name (string-ascii 64)) (description (string-ascii 256)) 
                               (model-type uint) (price-per-inference uint))
  (let (
    (model-id (+ (var-get total-models) u1))
    (owner tx-sender)
  )
    (asserts! (> (len name) u0) ERR_INVALID_PARAMETERS)
    (asserts! (and (>= model-type MODEL_TEXT) (<= model-type MODEL_VIDEO)) ERR_INVALID_PARAMETERS)
    (asserts! (> price-per-inference u0) ERR_INVALID_PARAMETERS)
    
    (map-set models { model-id: model-id }
      {
        owner: owner,
        name: name,
        description: description,
        model-type: model-type,
        price-per-inference: price-per-inference,
        total-inferences: u0,
        revenue-earned: u0,
        is-active: true,
        created-at: stacks-block-height
      }
    )
    (increment-model-counter)
    (ok model-id)
  )
)

(define-public (update-model-price (model-id uint) (new-price uint))
  (let (
    (model (unwrap! (map-get? models { model-id: model-id }) ERR_MODEL_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (get owner model)) ERR_NOT_AUTHORIZED)
    (asserts! (> new-price u0) ERR_INVALID_PARAMETERS)
    
    (map-set models { model-id: model-id }
      (merge model { price-per-inference: new-price })
    )
    (ok true)
  )
)

(define-public (toggle-model-status (model-id uint))
  (let (
    (model (unwrap! (map-get? models { model-id: model-id }) ERR_MODEL_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (get owner model)) ERR_NOT_AUTHORIZED)
    
    (map-set models { model-id: model-id }
      (merge model { is-active: (not (get is-active model)) })
    )
    (ok (not (get is-active model)))
  )
)

;; =============================================================================
;; PUBLIC FUNCTIONS - INFERENCE ENGINE
;; =============================================================================

(define-public (run-inference (model-id uint) (input-hash (buff 32)))
  (let (
    (user tx-sender)
    (model (unwrap! (map-get? models { model-id: model-id }) ERR_MODEL_NOT_FOUND))
    (profile (unwrap! (map-get? user-profiles { user: user }) ERR_USER_NOT_FOUND))
    (base-price (get price-per-inference model))
    (tier (get subscription-tier profile))
    (discounted-price (calculate-discounted-price base-price tier))
    (platform-fee (calculate-platform-fee discounted-price))
    (model-owner-cut (- discounted-price platform-fee))
    (user-balance (get account-balance profile))
    (inference-id (+ (var-get total-inferences) u1))
    (current-month (get-current-month))
    (monthly-stats (default-to 
      { inferences-used: u0, amount-spent: u0 }
      (map-get? monthly-usage { user: user, month: current-month })
    ))
  )
    (asserts! (get is-active model) ERR_MODEL_INACTIVE)
    (asserts! (>= user-balance discounted-price) ERR_INSUFFICIENT_BALANCE)
    (asserts! (is-subscription-active user) ERR_SUBSCRIPTION_EXPIRED)
    
    ;; Check monthly limits for the user's tier
    (let (
      (tier-benefits (unwrap-panic (map-get? subscription-benefits { tier: tier })))
      (monthly-limit (get monthly-inferences tier-benefits))
    )
      (asserts! (< (get inferences-used monthly-stats) monthly-limit) ERR_INFERENCE_LIMIT_EXCEEDED)
    )
    
    ;; Update user profile
    (map-set user-profiles { user: user }
      (merge profile {
        account-balance: (- user-balance discounted-price),
        total-spent: (+ (get total-spent profile) discounted-price),
        total-inferences: (+ (get total-inferences profile) u1)
      })
    )
    
    ;; Update model stats
    (map-set models { model-id: model-id }
      (merge model {
        total-inferences: (+ (get total-inferences model) u1),
        revenue-earned: (+ (get revenue-earned model) model-owner-cut)
      })
    )
    
    ;; Update monthly usage
    (map-set monthly-usage { user: user, month: current-month }
      {
        inferences-used: (+ (get inferences-used monthly-stats) u1),
        amount-spent: (+ (get amount-spent monthly-stats) discounted-price)
      }
    )
    
    ;; Log the inference
    (map-set inference-logs { inference-id: inference-id }
      {
        user: user,
        model-id: model-id,
        cost: discounted-price,
        timestamp: stacks-block-height,
        input-hash: input-hash
      }
    )
    
    ;; Update platform stats
    (increment-inference-counter)
    (var-set platform-revenue (+ (var-get platform-revenue) platform-fee))
    
    ;; Transfer payment to model owner
    (try! (as-contract (stx-transfer? model-owner-cut tx-sender (get owner model))))
    
    (ok inference-id)
  )
)

;; =============================================================================
;; PUBLIC FUNCTIONS - ADMIN
;; =============================================================================

(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (resume-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (var-set contract-paused false)
    (ok true)
  )
)

(define-public (withdraw-platform-revenue (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (<= amount (var-get platform-revenue)) ERR_INSUFFICIENT_FUNDS)
    (try! (as-contract (stx-transfer? amount tx-sender CONTRACT_OWNER)))
    (var-set platform-revenue (- (var-get platform-revenue) amount))
    (ok amount)
  )
)

;; =============================================================================
;; READ-ONLY FUNCTIONS
;; =============================================================================

(define-read-only (get-model-info (model-id uint))
  (map-get? models { model-id: model-id })
)

(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles { user: user })
)

(define-read-only (get-subscription-cost (tier uint) (months uint))
  (let (
    (base-costs (list u1000000 u5000000 u20000000)) ;; Basic, Premium, Enterprise
  )
    (match (element-at base-costs (- tier u1))
      cost (* cost months)
      u0
    )
  )
)

(define-read-only (get-inference-log (inference-id uint))
  (map-get? inference-logs { inference-id: inference-id })
)

(define-read-only (get-monthly-usage (user principal) (month uint))
  (map-get? monthly-usage { user: user, month: month })
)

(define-read-only (get-platform-stats)
  {
    total-models: (var-get total-models),
    total-users: (var-get total-users),
    total-inferences: (var-get total-inferences),
    platform-revenue: (var-get platform-revenue),
    contract-paused: (var-get contract-paused)
  }
)

(define-read-only (get-subscription-benefits (tier uint))
  (map-get? subscription-benefits { tier: tier })
)


(define-read-only (calculate-inference-cost (model-id uint) (user principal))
  (let (
    (model-data (map-get? models { model-id: model-id }))
    (user-data (map-get? user-profiles { user: user }))
  )
    (if (and (is-some model-data) (is-some user-data))
      (let (
        (model (unwrap-panic model-data))
        (profile (unwrap-panic user-data))
        (base-price (get price-per-inference model))
        (tier (get subscription-tier profile))
      )
        (some (calculate-discounted-price base-price tier))
      )
      none
    )
  )
)
