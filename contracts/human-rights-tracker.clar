;; Human Rights Tracker DAO
;; A decentralized system for reporting, tracking, and verifying human rights violations
;; Features: Immutable reporting, community verification, reputation system, and governance

;; ===== CONSTANTS =====
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-stake (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-voting-closed (err u105))
(define-constant err-invalid-status (err u106))
(define-constant err-unauthorized (err u107))

;; Minimum stake required to submit a report (in microSTX)
(define-constant min-report-stake u1000000) ;; 1 STX
(define-constant min-vote-stake u100000)   ;; 0.1 STX
(define-constant voting-period u1008)      ;; ~1 week in blocks
(define-constant verification-threshold u5) ;; Minimum votes needed

;; ===== DATA STRUCTURES =====

;; Report status enum
(define-constant status-pending u0)
(define-constant status-verified u1)
(define-constant status-disputed u2)
(define-constant status-rejected u3)

;; Report data structure
(define-map reports
  uint
  {
    reporter: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    location: (string-ascii 100),
    category: (string-ascii 50),
    evidence-hash: (string-ascii 64),
    stake: uint,
    status: uint,
    created-at: uint,
    verified-votes: uint,
    disputed-votes: uint,
    voting-deadline: uint
  }
)

;; User reputation system
(define-map user-reputation
  principal
  {
    reports-submitted: uint,
    verified-reports: uint,
    disputed-reports: uint,
    votes-cast: uint,
    reputation-score: uint,
    total-staked: uint
  }
)

;; Vote tracking
(define-map votes
  { report-id: uint, voter: principal }
  {
    vote: bool, ;; true = verify, false = dispute
    stake: uint,
    timestamp: uint
  }
)

;; Category tracking for analytics
(define-map categories
  (string-ascii 50)
  {
    total-reports: uint,
    verified-reports: uint,
    disputed-reports: uint
  }
)

;; DAO governance proposals
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    votes-for: uint,
    votes-against: uint,
    voting-deadline: uint,
    executed: bool,
    proposal-type: uint ;; 0=parameter change, 1=fund allocation, 2=admin action
  }
)

;; ===== STATE VARIABLES =====
(define-data-var next-report-id uint u1)
(define-data-var next-proposal-id uint u1)
(define-data-var total-reports uint u0)
(define-data-var total-verified-reports uint u0)
(define-data-var dao-treasury uint u0)
(define-data-var is-paused bool false)

;; ===== HELPER FUNCTIONS =====

;; Calculate reputation score based on user activity
(define-private (calculate-reputation (reports-submitted uint) (verified-reports uint) (disputed-reports uint) (votes-cast uint))
  (let (
    (base-score (* reports-submitted u10))
    (verification-bonus (* verified-reports u50))
    (dispute-penalty (* disputed-reports u25))
    (participation-bonus (* votes-cast u5))
  )
    (if (>= (+ base-score verification-bonus participation-bonus) dispute-penalty)
      (- (+ base-score verification-bonus participation-bonus) dispute-penalty)
      u0
    )
  )
)

;; Update user reputation
(define-private (update-reputation (user principal) (reports-change int) (verified-change int) (disputed-change int) (votes-change int))
  (let (
    (current-rep (default-to 
      { reports-submitted: u0, verified-reports: u0, disputed-reports: u0, votes-cast: u0, reputation-score: u0, total-staked: u0 }
      (map-get? user-reputation user)
    ))
    (new-reports (+ (get reports-submitted current-rep) (if (> reports-change 0) (to-uint reports-change) u0)))
    (new-verified (+ (get verified-reports current-rep) (if (> verified-change 0) (to-uint verified-change) u0)))
    (new-disputed (+ (get disputed-reports current-rep) (if (> disputed-change 0) (to-uint disputed-change) u0)))
    (new-votes (+ (get votes-cast current-rep) (if (> votes-change 0) (to-uint votes-change) u0)))
  )
    (map-set user-reputation user
      (merge current-rep {
        reports-submitted: new-reports,
        verified-reports: new-verified,
        disputed-reports: new-disputed,
        votes-cast: new-votes,
        reputation-score: (calculate-reputation new-reports new-verified new-disputed new-votes)
      })
    )
  )
)

;; Update category statistics
(define-private (update-category-stats (category (string-ascii 50)) (status-change uint))
  (let (
    (current-stats (default-to 
      { total-reports: u0, verified-reports: u0, disputed-reports: u0 }
      (map-get? categories category)
    ))
  )
    (map-set categories category
      (merge current-stats {
        total-reports: (+ (get total-reports current-stats) u1),
        verified-reports: (if (is-eq status-change status-verified) 
                           (+ (get verified-reports current-stats) u1)
                           (get verified-reports current-stats)),
        disputed-reports: (if (is-eq status-change status-disputed)
                           (+ (get disputed-reports current-stats) u1)
                           (get disputed-reports current-stats))
      })
    )
  )
)

;; ===== PUBLIC FUNCTIONS =====

;; Submit a human rights violation report
(define-public (submit-report 
  (title (string-ascii 100)) 
  (description (string-ascii 500)) 
  (location (string-ascii 100))
  (category (string-ascii 50))
  (evidence-hash (string-ascii 64))
  (stake-amount uint)
)
  (let (
    (report-id (var-get next-report-id))
    (current-block stacks-block-height)
  )
    (asserts! (not (var-get is-paused)) (err u999))
    (asserts! (>= stake-amount min-report-stake) err-insufficient-stake)
    
    ;; Transfer stake to contract
    (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))
    
    ;; Create report
    (map-set reports report-id {
      reporter: tx-sender,
      title: title,
      description: description,
      location: location,
      category: category,
      evidence-hash: evidence-hash,
      stake: stake-amount,
      status: status-pending,
      created-at: current-block,
      verified-votes: u0,
      disputed-votes: u0,
      voting-deadline: (+ current-block voting-period)
    })
    
    ;; Update counters and reputation
    (var-set next-report-id (+ report-id u1))
    (var-set total-reports (+ (var-get total-reports) u1))
    (update-reputation tx-sender 1 0 0 0)
    (update-category-stats category u0)
    
    (print {
      event: "report-submitted",
      report-id: report-id,
      reporter: tx-sender,
      category: category,
      stake: stake-amount
    })
    
    (ok report-id)
  )
)

;; Vote on a report (verify or dispute)
(define-public (vote-on-report (report-id uint) (verify bool) (stake-amount uint))
  (let (
    (report (unwrap! (map-get? reports report-id) err-not-found))
    (current-block stacks-block-height)
    (vote-key { report-id: report-id, voter: tx-sender })
  )
    (asserts! (not (var-get is-paused)) (err u999))
    (asserts! (>= stake-amount min-vote-stake) err-insufficient-stake)
    (asserts! (<= current-block (get voting-deadline report)) err-voting-closed)
    (asserts! (is-none (map-get? votes vote-key)) err-already-voted)
    
    ;; Transfer stake to contract
    (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))
    
    ;; Record vote
    (map-set votes vote-key {
      vote: verify,
      stake: stake-amount,
      timestamp: current-block
    })
    
    ;; Update report vote counts
    (map-set reports report-id
      (merge report {
        verified-votes: (if verify (+ (get verified-votes report) u1) (get verified-votes report)),
        disputed-votes: (if verify (get disputed-votes report) (+ (get disputed-votes report) u1))
      })
    )
    
    ;; Update voter reputation
    (update-reputation tx-sender 0 0 0 1)
    
    (print {
      event: "vote-cast",
      report-id: report-id,
      voter: tx-sender,
      vote: verify,
      stake: stake-amount
    })
    
    (ok true)
  )
)

;; Finalize report status after voting period
(define-public (finalize-report (report-id uint))
  (let (
    (report (unwrap! (map-get? reports report-id) err-not-found))
    (current-block stacks-block-height)
    (total-votes (+ (get verified-votes report) (get disputed-votes report)))
    (verified-votes (get verified-votes report))
    (disputed-votes (get disputed-votes report))
  )
    (asserts! (not (var-get is-paused)) (err u999))
    (asserts! (> current-block (get voting-deadline report)) err-voting-closed)
    (asserts! (is-eq (get status report) status-pending) err-invalid-status)
    (asserts! (>= total-votes verification-threshold) (err u108))
    
    (let (
      (new-status (if (> verified-votes disputed-votes) status-verified status-disputed))
    )
      ;; Update report status
      (map-set reports report-id (merge report { status: new-status }))
      
      ;; Update global counters and reporter reputation
      (if (is-eq new-status status-verified)
        (begin
          (var-set total-verified-reports (+ (var-get total-verified-reports) u1))
          (update-reputation (get reporter report) 0 1 0 0)
        )
        (update-reputation (get reporter report) 0 0 1 0)
      )
      
      ;; Update category statistics
      (update-category-stats (get category report) new-status)
      
      (print {
        event: "report-finalized",
        report-id: report-id,
        status: new-status,
        verified-votes: verified-votes,
        disputed-votes: disputed-votes
      })
      
      (ok new-status)
    )
  )
)

;; ===== DAO GOVERNANCE FUNCTIONS =====

;; Create a governance proposal
(define-public (create-proposal 
  (title (string-ascii 100)) 
  (description (string-ascii 500)) 
  (proposal-type uint)
)
  (let (
    (proposal-id (var-get next-proposal-id))
    (current-block stacks-block-height)
  )
    (asserts! (not (var-get is-paused)) (err u999))
    
    (map-set proposals proposal-id {
      proposer: tx-sender,
      title: title,
      description: description,
      votes-for: u0,
      votes-against: u0,
      voting-deadline: (+ current-block voting-period),
      executed: false,
      proposal-type: proposal-type
    })
    
    (var-set next-proposal-id (+ proposal-id u1))
    
    (print {
      event: "proposal-created",
      proposal-id: proposal-id,
      proposer: tx-sender,
      title: title
    })
    
    (ok proposal-id)
  )
)

;; Emergency pause function (owner only)
(define-public (toggle-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set is-paused (not (var-get is-paused)))
    (ok (var-get is-paused))
  )
)

;; ===== READ-ONLY FUNCTIONS =====

;; Get report details
(define-read-only (get-report (report-id uint))
  (map-get? reports report-id)
)

;; Get user reputation
(define-read-only (get-user-reputation (user principal))
  (map-get? user-reputation user)
)

;; Get category statistics
(define-read-only (get-category-stats (category (string-ascii 50)))
  (map-get? categories category)
)

;; Get vote details
(define-read-only (get-vote (report-id uint) (voter principal))
  (map-get? votes { report-id: report-id, voter: voter })
)

;; Get system statistics
(define-read-only (get-system-stats)
  {
    total-reports: (var-get total-reports),
    total-verified-reports: (var-get total-verified-reports),
    dao-treasury: (var-get dao-treasury),
    is-paused: (var-get is-paused),
    next-report-id: (var-get next-report-id)
  }
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Check if user has voted on a report
(define-read-only (has-voted (report-id uint) (voter principal))
  (is-some (map-get? votes { report-id: report-id, voter: voter }))
)

;; Get contract version
(define-read-only (get-contract-info)
  {
    name: "Human Rights Tracker DAO",
    version: "1.0.0",
    owner: contract-owner,
    min-report-stake: min-report-stake,
    min-vote-stake: min-vote-stake,
    voting-period: voting-period,
    verification-threshold: verification-threshold
  }
)
