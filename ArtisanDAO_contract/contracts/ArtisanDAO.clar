;; title: ArtisanDAO
;; version: 1.0.0
;; summary: Creative practitioner community governance platform
;; description: Artistic capability selection and showcase opportunity allocation through reputation-weighted voting mechanics

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-proposal-ended (err u106))
(define-constant err-proposal-active (err u107))
(define-constant err-insufficient-reputation (err u108))
(define-constant err-invalid-status (err u109))

;; Minimum reputation required to create proposals
(define-constant min-reputation-to-propose u10)

;; data vars
(define-data-var proposal-nonce uint u0)

;; data maps

;; Practitioners: stores reputation and registration status
(define-map practitioners
  principal
  {
    reputation: uint,
    total-contributions: uint,
    registered-at: uint,
    active: bool
  }
)

;; Showcase Opportunities: proposals for artistic showcases
(define-map showcase-proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    opportunity-type: (string-ascii 50),
    total-votes: uint,
    votes-for: uint,
    votes-against: uint,
    start-block: uint,
    end-block: uint,
    status: (string-ascii 20),
    selected-artisan: (optional principal)
  }
)

;; Votes: tracks who voted on what
(define-map votes
  { proposal-id: uint, voter: principal }
  {
    vote-weight: uint,
    vote-for: bool,
    voted-at: uint
  }
)

;; Artisan capabilities: track skills and specializations
(define-map artisan-capabilities
  principal
  {
    primary-skill: (string-ascii 50),
    secondary-skills: (list 5 (string-ascii 50)),
    portfolio-uri: (string-ascii 200),
    verified: bool
  }
)

;; public functions

;; Register as a practitioner in the DAO
(define-public (register-practitioner (primary-skill (string-ascii 50)) (portfolio-uri (string-ascii 200)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? practitioners caller)) err-already-exists)
    (ok (begin
      (map-set practitioners caller {
        reputation: u5,
        total-contributions: u0,
        registered-at: stacks-block-height,
        active: true
      })
      (map-set artisan-capabilities caller {
        primary-skill: primary-skill,
        secondary-skills: (list),
        portfolio-uri: portfolio-uri,
        verified: false
      })
    ))
  )
)

;; Update practitioner capabilities
(define-public (update-capabilities
    (primary-skill (string-ascii 50))
    (secondary-skills (list 5 (string-ascii 50)))
    (portfolio-uri (string-ascii 200)))
  (let
    (
      (caller tx-sender)
      (current-cap (unwrap! (map-get? artisan-capabilities caller) err-not-found))
    )
    (asserts! (is-some (map-get? practitioners caller)) err-not-found)
    (ok (map-set artisan-capabilities caller
      (merge current-cap {
        primary-skill: primary-skill,
        secondary-skills: secondary-skills,
        portfolio-uri: portfolio-uri
      })
    ))
  )
)

;; Create a showcase opportunity proposal
(define-public (create-showcase-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (opportunity-type (string-ascii 50))
    (duration-blocks uint))
  (let
    (
      (caller tx-sender)
      (practitioner-data (unwrap! (map-get? practitioners caller) err-not-found))
      (proposal-id (var-get proposal-nonce))
    )
    (asserts! (>= (get reputation practitioner-data) min-reputation-to-propose) err-insufficient-reputation)
    (asserts! (get active practitioner-data) err-unauthorized)
    (asserts! (> duration-blocks u0) err-invalid-amount)

    (map-set showcase-proposals proposal-id {
      proposer: caller,
      title: title,
      description: description,
      opportunity-type: opportunity-type,
      total-votes: u0,
      votes-for: u0,
      votes-against: u0,
      start-block: stacks-block-height,
      end-block: (+ stacks-block-height duration-blocks),
      status: "active",
      selected-artisan: none
    })

    (var-set proposal-nonce (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Vote on a showcase proposal (reputation-weighted)
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let
    (
      (caller tx-sender)
      (proposal (unwrap! (map-get? showcase-proposals proposal-id) err-not-found))
      (practitioner-data (unwrap! (map-get? practitioners caller) err-not-found))
      (vote-weight (get reputation practitioner-data))
    )
    ;; Check proposal is active
    (asserts! (is-eq (get status proposal) "active") err-proposal-ended)
    (asserts! (< stacks-block-height (get end-block proposal)) err-proposal-ended)

    ;; Check voter hasn't voted already
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: caller })) err-already-voted)

    ;; Check practitioner is active
    (asserts! (get active practitioner-data) err-unauthorized)

    ;; Record the vote
    (map-set votes
      { proposal-id: proposal-id, voter: caller }
      {
        vote-weight: vote-weight,
        vote-for: vote-for,
        voted-at: stacks-block-height
      }
    )

    ;; Update proposal vote counts
    (map-set showcase-proposals proposal-id
      (merge proposal {
        total-votes: (+ (get total-votes proposal) vote-weight),
        votes-for: (if vote-for
          (+ (get votes-for proposal) vote-weight)
          (get votes-for proposal)),
        votes-against: (if vote-for
          (get votes-against proposal)
          (+ (get votes-against proposal) vote-weight))
      })
    )

    (ok true)
  )
)

;; Finalize a proposal and select an artisan
(define-public (finalize-proposal (proposal-id uint) (selected-artisan principal))
  (let
    (
      (proposal (unwrap! (map-get? showcase-proposals proposal-id) err-not-found))
      (caller tx-sender)
    )
    ;; Only proposer or contract owner can finalize
    (asserts! (or (is-eq caller (get proposer proposal)) (is-eq caller contract-owner)) err-unauthorized)

    ;; Check proposal has ended
    (asserts! (>= stacks-block-height (get end-block proposal)) err-proposal-active)

    ;; Check proposal is still active
    (asserts! (is-eq (get status proposal) "active") err-invalid-status)

    ;; Check selected artisan exists
    (asserts! (is-some (map-get? practitioners selected-artisan)) err-not-found)

    ;; Update proposal status
    (map-set showcase-proposals proposal-id
      (merge proposal {
        status: "finalized",
        selected-artisan: (some selected-artisan)
      })
    )

    ;; Award reputation to selected artisan
    (try! (award-reputation selected-artisan u10))

    (ok true)
  )
)

;; Award reputation to a practitioner (only contract owner)
(define-public (award-reputation (practitioner principal) (amount uint))
  (let
    (
      (practitioner-data (unwrap! (map-get? practitioners practitioner) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)

    (ok (map-set practitioners practitioner
      (merge practitioner-data {
        reputation: (+ (get reputation practitioner-data) amount),
        total-contributions: (+ (get total-contributions practitioner-data) u1)
      })
    ))
  )
)

;; Deduct reputation (for governance violations)
(define-public (deduct-reputation (practitioner principal) (amount uint))
  (let
    (
      (practitioner-data (unwrap! (map-get? practitioners practitioner) err-not-found))
      (current-rep (get reputation practitioner-data))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)

    (ok (map-set practitioners practitioner
      (merge practitioner-data {
        reputation: (if (> current-rep amount) (- current-rep amount) u0)
      })
    ))
  )
)

;; Toggle practitioner active status
(define-public (toggle-practitioner-status (practitioner principal))
  (let
    (
      (practitioner-data (unwrap! (map-get? practitioners practitioner) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)

    (ok (map-set practitioners practitioner
      (merge practitioner-data {
        active: (not (get active practitioner-data))
      })
    ))
  )
)

;; Verify artisan capabilities (by contract owner or trusted verifier)
(define-public (verify-artisan (artisan principal))
  (let
    (
      (capabilities (unwrap! (map-get? artisan-capabilities artisan) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)

    (ok (map-set artisan-capabilities artisan
      (merge capabilities { verified: true })
    ))
  )
)

;; read only functions

;; Get practitioner details
(define-read-only (get-practitioner (practitioner principal))
  (ok (unwrap! (map-get? practitioners practitioner) err-not-found))
)

;; Get artisan capabilities
(define-read-only (get-artisan-capabilities (artisan principal))
  (ok (unwrap! (map-get? artisan-capabilities artisan) err-not-found))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (ok (unwrap! (map-get? showcase-proposals proposal-id) err-not-found))
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (ok (unwrap! (map-get? votes { proposal-id: proposal-id, voter: voter }) err-not-found))
)

;; Get current proposal nonce (total proposals created)
(define-read-only (get-proposal-count)
  (ok (var-get proposal-nonce))
)

;; Check if a practitioner can create proposals
(define-read-only (can-create-proposal (practitioner principal))
  (match (map-get? practitioners practitioner)
    practitioner-data (ok (and
      (>= (get reputation practitioner-data) min-reputation-to-propose)
      (get active practitioner-data)
    ))
    (ok false)
  )
)

;; Calculate proposal approval percentage
(define-read-only (get-proposal-approval-rate (proposal-id uint))
  (match (map-get? showcase-proposals proposal-id)
    proposal
      (let
        (
          (total (get total-votes proposal))
          (for-votes (get votes-for proposal))
        )
        (if (> total u0)
          (ok (/ (* for-votes u100) total))
          (ok u0)
        )
      )
    err-not-found
  )
)

;; Get practitioner's voting power
(define-read-only (get-voting-power (practitioner principal))
  (match (map-get? practitioners practitioner)
    practitioner-data (ok (get reputation practitioner-data))
    err-not-found
  )
)
