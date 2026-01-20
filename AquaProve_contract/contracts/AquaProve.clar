;; title: AquaProve
;; version: 1.0.0
;; summary: Tokenized water quality verification system
;; description: Tokenizes water quality data, leveraging decentralized oracles for on-chain purity and source verification.

;; ============================================
;; TRAITS
;; ============================================

;; ============================================
;; TOKEN DEFINITIONS
;; ============================================

;; NFT representing verified water quality certificates
(define-non-fungible-token water-quality-certificate uint)

;; Fungible token for governance/rewards
(define-fungible-token aqua-token)

;; ============================================
;; CONSTANTS
;; ============================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ORACLE-NOT-REGISTERED (err u101))
(define-constant ERR-INVALID-DATA (err u102))
(define-constant ERR-CERTIFICATE-NOT-FOUND (err u103))
(define-constant ERR-ALREADY-VERIFIED (err u104))
(define-constant ERR-INSUFFICIENT-ORACLES (err u105))
(define-constant ERR-SOURCE-NOT-FOUND (err u106))
(define-constant ERR-ORACLE-ALREADY-REGISTERED (err u107))
(define-constant ERR-INVALID-PURITY-LEVEL (err u108))
(define-constant ERR-VERIFICATION-EXPIRED (err u109))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Minimum oracles required for consensus
(define-constant MIN-ORACLE-CONSENSUS u2)

;; Verification validity period (in blocks, ~7 days)
(define-constant VERIFICATION-VALIDITY-PERIOD u1008)

;; Purity level thresholds (parts per million scale, 0-1000000)
(define-constant PURITY-EXCELLENT u950000)
(define-constant PURITY-GOOD u800000)
(define-constant PURITY-ACCEPTABLE u600000)

;; ============================================
;; DATA VARIABLES
;; ============================================

;; Certificate counter
(define-data-var certificate-counter uint u0)

;; Oracle counter
(define-data-var oracle-counter uint u0)

;; Total registered water sources
(define-data-var source-counter uint u0)

;; Contract paused state
(define-data-var contract-paused bool false)

;; ============================================
;; DATA MAPS
;; ============================================

;; Registered oracles
(define-map oracles
  principal
  {
    oracle-id: uint,
    name: (string-ascii 64),
    reputation-score: uint,
    total-verifications: uint,
    is-active: bool,
    registered-at: uint
  }
)

;; Water sources registry
(define-map water-sources
  uint
  {
    source-id: uint,
    owner: principal,
    name: (string-ascii 128),
    location-hash: (buff 32),
    source-type: (string-ascii 32),
    registered-at: uint,
    is-active: bool
  }
)

;; Water quality certificates
(define-map certificates
  uint
  {
    certificate-id: uint,
    source-id: uint,
    owner: principal,
    purity-level: uint,
    ph-level: uint,
    contaminant-count: uint,
    verification-block: uint,
    expiration-block: uint,
    oracle-count: uint,
    status: (string-ascii 16)
  }
)

;; Oracle verifications for pending certificates
(define-map oracle-verifications
  { certificate-id: uint, oracle: principal }
  {
    purity-level: uint,
    ph-level: uint,
    contaminant-count: uint,
    verified-at: uint
  }
)

;; Pending verification data aggregation
(define-map pending-verifications
  uint
  {
    source-id: uint,
    requester: principal,
    oracle-submissions: uint,
    total-purity: uint,
    total-ph: uint,
    total-contaminants: uint,
    created-at: uint
  }
)

;; Source ownership mapping
(define-map source-owners
  { owner: principal, source-id: uint }
  bool
)

;; ============================================
;; PRIVATE FUNCTIONS
;; ============================================

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

;; Check if oracle is registered and active
(define-private (is-valid-oracle (oracle principal))
  (match (map-get? oracles oracle)
    oracle-data (get is-active oracle-data)
    false
  )
)

;; Calculate average from oracle submissions
(define-private (calculate-average (total uint) (count uint))
  (if (> count u0)
    (/ total count)
    u0
  )
)

;; Determine purity grade based on level
(define-private (get-purity-grade (purity-level uint))
  (if (>= purity-level PURITY-EXCELLENT)
    "excellent"
    (if (>= purity-level PURITY-GOOD)
      "good"
      (if (>= purity-level PURITY-ACCEPTABLE)
        "acceptable"
        "poor"
      )
    )
  )
)

;; ============================================
;; PUBLIC FUNCTIONS
;; ============================================

;; Register a new oracle
(define-public (register-oracle (oracle principal) (name (string-ascii 64)))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? oracles oracle)) ERR-ORACLE-ALREADY-REGISTERED)
    (let
      (
        (oracle-id (+ (var-get oracle-counter) u1))
      )
      (map-set oracles oracle
        {
          oracle-id: oracle-id,
          name: name,
          reputation-score: u100,
          total-verifications: u0,
          is-active: true,
          registered-at: stacks-block-height
        }
      )
      (var-set oracle-counter oracle-id)
      (ok oracle-id)
    )
  )
)

;; Deactivate an oracle
(define-public (deactivate-oracle (oracle principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (match (map-get? oracles oracle)
      oracle-data
        (begin
          (map-set oracles oracle (merge oracle-data { is-active: false }))
          (ok true)
        )
      ERR-ORACLE-NOT-REGISTERED
    )
  )
)

;; Register a new water source
(define-public (register-water-source
  (name (string-ascii 128))
  (location-hash (buff 32))
  (source-type (string-ascii 32))
)
  (let
    (
      (source-id (+ (var-get source-counter) u1))
    )
    (map-set water-sources source-id
      {
        source-id: source-id,
        owner: tx-sender,
        name: name,
        location-hash: location-hash,
        source-type: source-type,
        registered-at: stacks-block-height,
        is-active: true
      }
    )
    (map-set source-owners { owner: tx-sender, source-id: source-id } true)
    (var-set source-counter source-id)
    (ok source-id)
  )
)

;; Request water quality verification (initiates oracle verification process)
(define-public (request-verification (source-id uint))
  (let
    (
      (certificate-id (+ (var-get certificate-counter) u1))
    )
    (asserts! (is-some (map-get? water-sources source-id)) ERR-SOURCE-NOT-FOUND)
    (map-set pending-verifications certificate-id
      {
        source-id: source-id,
        requester: tx-sender,
        oracle-submissions: u0,
        total-purity: u0,
        total-ph: u0,
        total-contaminants: u0,
        created-at: stacks-block-height
      }
    )
    (var-set certificate-counter certificate-id)
    (ok certificate-id)
  )
)

;; Oracle submits verification data
(define-public (submit-oracle-verification
  (certificate-id uint)
  (purity-level uint)
  (ph-level uint)
  (contaminant-count uint)
)
  (begin
    (asserts! (is-valid-oracle tx-sender) ERR-ORACLE-NOT-REGISTERED)
    (asserts! (<= purity-level u1000000) ERR-INVALID-PURITY-LEVEL)
    (asserts! (is-none (map-get? oracle-verifications { certificate-id: certificate-id, oracle: tx-sender })) ERR-ALREADY-VERIFIED)

    (match (map-get? pending-verifications certificate-id)
      pending-data
        (let
          (
            (new-submission-count (+ (get oracle-submissions pending-data) u1))
            (new-total-purity (+ (get total-purity pending-data) purity-level))
            (new-total-ph (+ (get total-ph pending-data) ph-level))
            (new-total-contaminants (+ (get total-contaminants pending-data) contaminant-count))
          )
          ;; Record individual oracle verification
          (map-set oracle-verifications
            { certificate-id: certificate-id, oracle: tx-sender }
            {
              purity-level: purity-level,
              ph-level: ph-level,
              contaminant-count: contaminant-count,
              verified-at: stacks-block-height
            }
          )

          ;; Update oracle stats
          (match (map-get? oracles tx-sender)
            oracle-data
              (map-set oracles tx-sender
                (merge oracle-data
                  { total-verifications: (+ (get total-verifications oracle-data) u1) }
                )
              )
            false
          )

          ;; Update pending verification aggregation
          (map-set pending-verifications certificate-id
            (merge pending-data
              {
                oracle-submissions: new-submission-count,
                total-purity: new-total-purity,
                total-ph: new-total-ph,
                total-contaminants: new-total-contaminants
              }
            )
          )

          (ok new-submission-count)
        )
      ERR-CERTIFICATE-NOT-FOUND
    )
  )
)

;; Finalize verification and mint certificate NFT
(define-public (finalize-verification (certificate-id uint))
  (match (map-get? pending-verifications certificate-id)
    pending-data
      (begin
        (asserts! (>= (get oracle-submissions pending-data) MIN-ORACLE-CONSENSUS) ERR-INSUFFICIENT-ORACLES)
        (let
          (
            (oracle-count (get oracle-submissions pending-data))
            (avg-purity (calculate-average (get total-purity pending-data) oracle-count))
            (avg-ph (calculate-average (get total-ph pending-data) oracle-count))
            (avg-contaminants (calculate-average (get total-contaminants pending-data) oracle-count))
            (requester (get requester pending-data))
          )
          ;; Create certificate record
          (map-set certificates certificate-id
            {
              certificate-id: certificate-id,
              source-id: (get source-id pending-data),
              owner: requester,
              purity-level: avg-purity,
              ph-level: avg-ph,
              contaminant-count: avg-contaminants,
              verification-block: stacks-block-height,
              expiration-block: (+ stacks-block-height VERIFICATION-VALIDITY-PERIOD),
              oracle-count: oracle-count,
              status: "verified"
            }
          )

          ;; Mint NFT certificate
          (try! (nft-mint? water-quality-certificate certificate-id requester))

          ;; Reward requester with AQUA tokens
          (try! (ft-mint? aqua-token u100 requester))

          (ok certificate-id)
        )
      )
    ERR-CERTIFICATE-NOT-FOUND
  )
)

;; Transfer water quality certificate
(define-public (transfer-certificate (certificate-id uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender (unwrap! (nft-get-owner? water-quality-certificate certificate-id) ERR-CERTIFICATE-NOT-FOUND)) ERR-NOT-AUTHORIZED)
    (try! (nft-transfer? water-quality-certificate certificate-id tx-sender recipient))
    (match (map-get? certificates certificate-id)
      cert-data
        (begin
          (map-set certificates certificate-id (merge cert-data { owner: recipient }))
          (ok true)
        )
      ERR-CERTIFICATE-NOT-FOUND
    )
  )
)

;; Renew certificate verification
(define-public (renew-certificate (certificate-id uint))
  (match (map-get? certificates certificate-id)
    cert-data
      (begin
        (asserts! (is-eq tx-sender (get owner cert-data)) ERR-NOT-AUTHORIZED)
        ;; Reset pending verification for re-verification
        (map-set pending-verifications certificate-id
          {
            source-id: (get source-id cert-data),
            requester: tx-sender,
            oracle-submissions: u0,
            total-purity: u0,
            total-ph: u0,
            total-contaminants: u0,
            created-at: stacks-block-height
          }
        )
        (ok certificate-id)
      )
    ERR-CERTIFICATE-NOT-FOUND
  )
)

;; Admin: Pause contract
(define-public (pause-contract)
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (var-set contract-paused true)
    (ok true)
  )
)

;; Admin: Unpause contract
(define-public (unpause-contract)
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (var-set contract-paused false)
    (ok true)
  )
)

;; ============================================
;; READ-ONLY FUNCTIONS
;; ============================================

;; Get certificate details
(define-read-only (get-certificate (certificate-id uint))
  (map-get? certificates certificate-id)
)

;; Get water source details
(define-read-only (get-water-source (source-id uint))
  (map-get? water-sources source-id)
)

;; Get oracle details
(define-read-only (get-oracle (oracle principal))
  (map-get? oracles oracle)
)

;; Get pending verification status
(define-read-only (get-pending-verification (certificate-id uint))
  (map-get? pending-verifications certificate-id)
)

;; Check if certificate is valid (not expired)
(define-read-only (is-certificate-valid (certificate-id uint))
  (match (map-get? certificates certificate-id)
    cert-data
      (and
        (is-eq (get status cert-data) "verified")
        (< stacks-block-height (get expiration-block cert-data))
      )
    false
  )
)

;; Get certificate purity grade
(define-read-only (get-certificate-grade (certificate-id uint))
  (match (map-get? certificates certificate-id)
    cert-data (some (get-purity-grade (get purity-level cert-data)))
    none
  )
)

;; Get oracle verification for a certificate
(define-read-only (get-oracle-verification (certificate-id uint) (oracle principal))
  (map-get? oracle-verifications { certificate-id: certificate-id, oracle: oracle })
)

;; Get total certificates issued
(define-read-only (get-total-certificates)
  (var-get certificate-counter)
)

;; Get total registered oracles
(define-read-only (get-total-oracles)
  (var-get oracle-counter)
)

;; Get total water sources
(define-read-only (get-total-sources)
  (var-get source-counter)
)

;; Check if contract is paused
(define-read-only (is-paused)
  (var-get contract-paused)
)

;; Get certificate NFT owner
(define-read-only (get-certificate-owner (certificate-id uint))
  (nft-get-owner? water-quality-certificate certificate-id)
)

;; Check if source is owned by principal
(define-read-only (is-source-owner (owner principal) (source-id uint))
  (default-to false (map-get? source-owners { owner: owner, source-id: source-id }))
)
