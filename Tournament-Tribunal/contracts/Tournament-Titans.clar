;; Professional Esports Guild Smart Contract
;; A decentralized platform for managing competitive gaming teams,
;; handling player rosters, tournament sponsorships, prize distribution, and gaming equipment pooling

;; Access control and validation error constants
(define-constant ERR-UNAUTHORIZED-OPERATION (err u1))
(define-constant ERR-PLAYER-NOT-REGISTERED (err u2))
(define-constant ERR-PLAYER-ALREADY-EXISTS (err u3))
(define-constant ERR-INSUFFICIENT-TREASURY (err u4))
(define-constant ERR-INVALID-VALUE (err u5))
(define-constant ERR-TOURNAMENT-NOT-FOUND (err u6))
(define-constant ERR-TOURNAMENT-ALREADY-REGISTERED (err u7))
(define-constant ERR-TOURNAMENT-NOT-LIVE (err u8))
(define-constant ERR-INVALID-REPUTATION-SCORE (err u9))
(define-constant ERR-PRIZE-CLAIM-UNAVAILABLE (err u10))
(define-constant ERR-POLL-EXPIRED (err u11))
(define-constant ERR-ALREADY-PARTICIPATED (err u12))
(define-constant ERR-MINIMUM-ROSTER-SIZE (err u13))
(define-constant ERR-INVALID-INPUT_DATA (err u14))
(define-constant ERR-TEXT-LENGTH-VIOLATION (err u15))

;; Guild governance and operational constants
(define-constant guild-commander tx-sender)
(define-constant minimum-player-roster u3)
(define-constant maximum-reputation-cap u40)
(define-constant poll-duration-blocks u1008)
(define-constant maximum-tournament-duration u52560)

;; Player roster data structure with comprehensive tracking
(define-map esports-player-roster
  principal
  {
    reputation-score: uint,
    total-sponsorship-contributed: uint,
    roster-join-block: uint,
    active-player-status: bool
  }
)

;; Tournament and competition management structure
(define-map tournament-competition-registry
  uint
  {
    tournament-name: (string-ascii 50),
    tournament-details: (string-ascii 200),
    sponsorship-target: uint,
    current-sponsorship-raised: uint,
    projected-prize-pool: uint,
    competition-phase: (string-ascii 20),
    registration-block: uint,
    tournament-end-block: uint,
    team-captain: principal
  }
)

;; Prize pool tracking and distribution management
(define-map tournament-prize-ledger
  uint
  {
    total-prizes-won: uint,
    prizes-distributed: uint,
    last-prize-payout-block: uint
  }
)

;; Individual player sponsorship per tournament tracking
(define-map player-tournament-sponsorships
  { tournament-id: uint, sponsoring-player: principal }
  {
    sponsorship-amount: uint,
    sponsorship-block: uint
  }
)

;; Democratic governance poll system
(define-map guild-governance-polls
  uint
  {
    poll-initiator: principal,
    poll-question: (string-ascii 100),
    poll-detailed-info: (string-ascii 300),
    poll-category: (string-ascii 30),
    target-player-address: (optional principal),
    budget-allocation: (optional uint),
    approval-count: uint,
    rejection-count: uint,
    poll-deadline-block: uint,
    poll-finalized: bool
  }
)

;; Player voting participation tracking
(define-map player-poll-participation
  { poll-reference-id: uint, participant-player: principal }
  { has-voted: bool, vote-direction: (string-ascii 10) }
)

;; Global state management variables
(define-data-var next-tournament-id uint u1)
(define-data-var next-poll-id uint u1)
(define-data-var total-active-players uint u0)
(define-data-var total-reputation-points uint u0)
(define-data-var guild-treasury-balance uint u0)

;; String validation utility functions
(define-private (verify-string-boundaries (text (string-ascii 300)) (minimum uint) (maximum uint))
  (let ((length (len text)))
    (and (>= length minimum) (<= length maximum))
  )
)

(define-private (validate-tournament-name (name (string-ascii 50)))
  (verify-string-boundaries name u1 u50)
)

(define-private (validate-tournament-details (details (string-ascii 200)))
  (verify-string-boundaries details u1 u200)
)

(define-private (validate-poll-question (question (string-ascii 100)))
  (verify-string-boundaries question u1 u100)
)

(define-private (validate-poll-info (info (string-ascii 300)))
  (verify-string-boundaries info u1 u300)
)

(define-private (validate-poll-category (category (string-ascii 30)))
  (or (is-eq category "ADD_MEMBER")
      (is-eq category "REMOVE_MEMBER")
      (is-eq category "FUND_ALLOCATION")
      (is-eq category "POLICY_CHANGE")
      (is-eq category "OTHER"))
)

(define-private (validate-target-player-needed (category (string-ascii 30)) (target (optional principal)))
  (if (or (is-eq category "ADD_MEMBER") (is-eq category "REMOVE_MEMBER"))
    (is-some target)
    true
  )
)

(define-private (validate-budget-needed (category (string-ascii 30)) (budget (optional uint)))
  (if (is-eq category "FUND_ALLOCATION")
    (match budget
      value (> value u0)
      false
    )
    true
  )
)

;; Player roster management functions
(define-public (recruit-new-player (player-address principal) (initial-reputation uint))
  (let (
    (existing-player (map-get? esports-player-roster player-address))
    (current-reputation-total (var-get total-reputation-points))
    (updated-reputation-total (+ current-reputation-total initial-reputation))
    (reputation-percentage (/ (* initial-reputation u100) updated-reputation-total))
  )
    (asserts! (is-none existing-player) ERR-PLAYER-ALREADY-EXISTS)
    (asserts! (<= reputation-percentage maximum-reputation-cap) ERR-INVALID-REPUTATION-SCORE)
    (asserts! (> initial-reputation u0) ERR-INVALID-VALUE)
    
    (map-set esports-player-roster player-address {
      reputation-score: initial-reputation,
      total-sponsorship-contributed: u0,
      roster-join-block: block-height,
      active-player-status: true
    })
    
    (var-set total-active-players (+ (var-get total-active-players) u1))
    (var-set total-reputation-points updated-reputation-total)
    
    (ok true)
  )
)

(define-public (remove-player-from-roster (target-player principal))
  (let (
    (player-record (unwrap! (map-get? esports-player-roster target-player) ERR-PLAYER-NOT-REGISTERED))
    (player-reputation (get reputation-score player-record))
    (current-player-count (var-get total-active-players))
    (current-reputation-total (var-get total-reputation-points))
  )
    (asserts! (is-eq tx-sender guild-commander) ERR-UNAUTHORIZED-OPERATION)
    (asserts! (get active-player-status player-record) ERR-PLAYER-NOT-REGISTERED)
    (asserts! (> current-player-count minimum-player-roster) ERR-MINIMUM-ROSTER-SIZE)
    (asserts! (>= current-reputation-total player-reputation) ERR-INVALID-VALUE)
    
    (map-set esports-player-roster target-player 
      {
        reputation-score: (get reputation-score player-record),
        total-sponsorship-contributed: (get total-sponsorship-contributed player-record),
        roster-join-block: (get roster-join-block player-record),
        active-player-status: false
      }
    )
    
    (var-set total-active-players (- current-player-count u1))
    (var-set total-reputation-points (- current-reputation-total player-reputation))
    
    (ok true)
  )
)

;; Tournament registration and sponsorship
(define-public (register-tournament 
  (tournament-name (string-ascii 50))
  (tournament-details (string-ascii 200))
  (sponsorship-goal uint)
  (estimated-prizes uint)
  (duration-blocks uint)
)
  (let (
    (tournament-id (var-get next-tournament-id))
    (registrant-data (unwrap! (map-get? esports-player-roster tx-sender) ERR-PLAYER-NOT-REGISTERED))
    (validated-name tournament-name)
    (validated-details tournament-details)
    (validated-duration duration-blocks)
    (validated-prizes estimated-prizes)
  )
    (asserts! (get active-player-status registrant-data) ERR-UNAUTHORIZED-OPERATION)
    (asserts! (validate-tournament-name validated-name) ERR-TEXT-LENGTH-VIOLATION)
    (asserts! (validate-tournament-details validated-details) ERR-TEXT-LENGTH-VIOLATION)
    (asserts! (> sponsorship-goal u0) ERR-INVALID-VALUE)
    (asserts! (>= validated-prizes u0) ERR-INVALID-VALUE)
    (asserts! (and (> validated-duration u0) (<= validated-duration maximum-tournament-duration)) ERR-INVALID-INPUT_DATA)
    (asserts! (<= validated-duration (- u340282366920938463463374607431768211455 block-height)) ERR-INVALID-INPUT_DATA)
    
    (map-set tournament-competition-registry tournament-id {
      tournament-name: validated-name,
      tournament-details: validated-details,
      sponsorship-target: sponsorship-goal,
      current-sponsorship-raised: u0,
      projected-prize-pool: validated-prizes,
      competition-phase: "FUNDING",
      registration-block: block-height,
      tournament-end-block: (+ block-height validated-duration),
      team-captain: tx-sender
    })
    
    (map-set tournament-prize-ledger tournament-id {
      total-prizes-won: u0,
      prizes-distributed: u0,
      last-prize-payout-block: u0
    })
    
    (var-set next-tournament-id (+ tournament-id u1))
    
    (ok tournament-id)
  )
)

(define-public (sponsor-tournament (tournament-id uint) (sponsorship-amount uint))
  (let (
    (tournament-data (unwrap! (map-get? tournament-competition-registry tournament-id) ERR-TOURNAMENT-NOT-FOUND))
    (sponsor-data (unwrap! (map-get? esports-player-roster tx-sender) ERR-PLAYER-NOT-REGISTERED))
    (current-raised (get current-sponsorship-raised tournament-data))
    (target-amount (get sponsorship-target tournament-data))
    (updated-raised (+ current-raised sponsorship-amount))
    (treasury-balance (var-get guild-treasury-balance))
    (sponsor-total (get total-sponsorship-contributed sponsor-data))
  )
    (asserts! (get active-player-status sponsor-data) ERR-UNAUTHORIZED-OPERATION)
    (asserts! (is-eq (get competition-phase tournament-data) "FUNDING") ERR-TOURNAMENT-NOT-LIVE)
    (asserts! (> sponsorship-amount u0) ERR-INVALID-VALUE)
    (asserts! (<= updated-raised target-amount) ERR-INVALID-VALUE)
    (asserts! (<= sponsorship-amount (- u340282366920938463463374607431768211455 treasury-balance)) ERR-INVALID-VALUE)
    (asserts! (<= sponsorship-amount (- u340282366920938463463374607431768211455 sponsor-total)) ERR-INVALID-VALUE)
    
    (map-set player-tournament-sponsorships 
      { tournament-id: tournament-id, sponsoring-player: tx-sender }
      {
        sponsorship-amount: sponsorship-amount,
        sponsorship-block: block-height
      }
    )
    
    (map-set tournament-competition-registry tournament-id 
      {
        tournament-name: (get tournament-name tournament-data),
        tournament-details: (get tournament-details tournament-data),
        sponsorship-target: (get sponsorship-target tournament-data),
        current-sponsorship-raised: updated-raised,
        projected-prize-pool: (get projected-prize-pool tournament-data),
        competition-phase: (if (is-eq updated-raised target-amount) "ACTIVE" "FUNDING"),
        registration-block: (get registration-block tournament-data),
        tournament-end-block: (get tournament-end-block tournament-data),
        team-captain: (get team-captain tournament-data)
      }
    )
    
    (map-set esports-player-roster tx-sender 
      {
        reputation-score: (get reputation-score sponsor-data),
        total-sponsorship-contributed: (+ sponsor-total sponsorship-amount),
        roster-join-block: (get roster-join-block sponsor-data),
        active-player-status: (get active-player-status sponsor-data)
      }
    )
    
    (var-set guild-treasury-balance (+ treasury-balance sponsorship-amount))
    
    (ok true)
  )
)

(define-public (log-tournament-winnings (tournament-id uint) (prize-amount uint))
  (let (
    (tournament-data (unwrap! (map-get? tournament-competition-registry tournament-id) ERR-TOURNAMENT-NOT-FOUND))
    (prize-data (unwrap! (map-get? tournament-prize-ledger tournament-id) ERR-TOURNAMENT-NOT-FOUND))
    (treasury-balance (var-get guild-treasury-balance))
    (current-prizes (get total-prizes-won prize-data))
  )
    (asserts! (is-eq tx-sender (get team-captain tournament-data)) ERR-UNAUTHORIZED-OPERATION)
    (asserts! (is-eq (get competition-phase tournament-data) "ACTIVE") ERR-TOURNAMENT-NOT-LIVE)
    (asserts! (> prize-amount u0) ERR-INVALID-VALUE)
    (asserts! (<= prize-amount (- u340282366920938463463374607431768211455 treasury-balance)) ERR-INVALID-VALUE)
    (asserts! (<= prize-amount (- u340282366920938463463374607431768211455 current-prizes)) ERR-INVALID-VALUE)
    
    (map-set tournament-prize-ledger tournament-id 
      {
        total-prizes-won: (+ current-prizes prize-amount),
        prizes-distributed: (get prizes-distributed prize-data),
        last-prize-payout-block: (get last-prize-payout-block prize-data)
      }
    )
    
    (var-set guild-treasury-balance (+ treasury-balance prize-amount))
    
    (ok true)
  )
)

;; Prize distribution system
(define-public (distribute-tournament-prizes (tournament-id uint))
  (let (
    (tournament-data (unwrap! (map-get? tournament-competition-registry tournament-id) ERR-TOURNAMENT-NOT-FOUND))
    (prize-data (unwrap! (map-get? tournament-prize-ledger tournament-id) ERR-TOURNAMENT-NOT-FOUND))
    (total-prizes (get total-prizes-won prize-data))
    (distributed (get prizes-distributed prize-data))
    (available-prizes (- total-prizes distributed))
  )
    (asserts! (is-eq tx-sender (get team-captain tournament-data)) ERR-UNAUTHORIZED-OPERATION)
    (asserts! (> available-prizes u0) ERR-INSUFFICIENT-TREASURY)
    
    (map-set tournament-prize-ledger tournament-id 
      {
        total-prizes-won: (get total-prizes-won prize-data),
        prizes-distributed: total-prizes,
        last-prize-payout-block: block-height
      }
    )
    
    (ok available-prizes)
  )
)

(define-read-only (calculate-player-prize-share (tournament-id uint) (player-address principal))
  (let (
    (tournament-data (map-get? tournament-competition-registry tournament-id))
    (sponsorship-data (map-get? player-tournament-sponsorships { tournament-id: tournament-id, sponsoring-player: player-address }))
  )
    (match tournament-data
      tournament (match sponsorship-data
        sponsorship (let (
          (player-sponsorship (get sponsorship-amount sponsorship))
          (total-raised (get current-sponsorship-raised tournament))
        )
          (if (> total-raised u0)
            (some (/ (* player-sponsorship u100) total-raised))
            none
          )
        )
        none
      )
      none
    )
  )
)

;; Democratic governance system
(define-public (create-guild-poll 
  (poll-question (string-ascii 100))
  (poll-info (string-ascii 300))
  (poll-category (string-ascii 30))
  (target-player (optional principal))
  (budget (optional uint))
)
  (let (
    (poll-id (var-get next-poll-id))
    (initiator-data (unwrap! (map-get? esports-player-roster tx-sender) ERR-PLAYER-NOT-REGISTERED))
    (validated-question poll-question)
    (validated-info poll-info)
    (validated-category poll-category)
  )
    (asserts! (get active-player-status initiator-data) ERR-UNAUTHORIZED-OPERATION)
    (asserts! (validate-poll-question validated-question) ERR-TEXT-LENGTH-VIOLATION)
    (asserts! (validate-poll-info validated-info) ERR-TEXT-LENGTH-VIOLATION)
    (asserts! (validate-poll-category validated-category) ERR-INVALID-INPUT_DATA)
    (asserts! (validate-target-player-needed validated-category target-player) ERR-INVALID-INPUT_DATA)
    (asserts! (validate-budget-needed validated-category budget) ERR-INVALID-VALUE)
    (asserts! (<= poll-duration-blocks (- u340282366920938463463374607431768211455 block-height)) ERR-INVALID-INPUT_DATA)
    
    (map-set guild-governance-polls poll-id {
      poll-initiator: tx-sender,
      poll-question: validated-question,
      poll-detailed-info: validated-info,
      poll-category: validated-category,
      target-player-address: target-player,
      budget-allocation: budget,
      approval-count: u0,
      rejection-count: u0,
      poll-deadline-block: (+ block-height poll-duration-blocks),
      poll-finalized: false
    })
    
    (var-set next-poll-id (+ poll-id u1))
    
    (ok poll-id)
  )
)

(define-public (submit-poll-vote (poll-id uint) (vote-approve bool))
  (let (
    (poll-data (unwrap! (map-get? guild-governance-polls poll-id) ERR-TOURNAMENT-NOT-FOUND))
    (voter-data (unwrap! (map-get? esports-player-roster tx-sender) ERR-PLAYER-NOT-REGISTERED))
    (existing-vote (map-get? player-poll-participation { poll-reference-id: poll-id, participant-player: tx-sender }))
    (voter-reputation (get reputation-score voter-data))
    (current-approvals (get approval-count poll-data))
    (current-rejections (get rejection-count poll-data))
  )
    (asserts! (get active-player-status voter-data) ERR-UNAUTHORIZED-OPERATION)
    (asserts! (< block-height (get poll-deadline-block poll-data)) ERR-POLL-EXPIRED)
    (asserts! (is-none existing-vote) ERR-ALREADY-PARTICIPATED)
    (asserts! (> voter-reputation u0) ERR-INVALID-VALUE)
    
    (if vote-approve
      (asserts! (<= voter-reputation (- u340282366920938463463374607431768211455 current-approvals)) ERR-INVALID-VALUE)
      (asserts! (<= voter-reputation (- u340282366920938463463374607431768211455 current-rejections)) ERR-INVALID-VALUE)
    )
    
    (map-set player-poll-participation 
      { poll-reference-id: poll-id, participant-player: tx-sender }
      { has-voted: true, vote-direction: (if vote-approve "FOR" "AGAINST") }
    )
    
    (map-set guild-governance-polls poll-id 
      {
        poll-initiator: (get poll-initiator poll-data),
        poll-question: (get poll-question poll-data),
        poll-detailed-info: (get poll-detailed-info poll-data),
        poll-category: (get poll-category poll-data),
        target-player-address: (get target-player-address poll-data),
        budget-allocation: (get budget-allocation poll-data),
        approval-count: (if vote-approve 
          (+ current-approvals voter-reputation)
          current-approvals
        ),
        rejection-count: (if vote-approve 
          current-rejections
          (+ current-rejections voter-reputation)
        ),
        poll-deadline-block: (get poll-deadline-block poll-data),
        poll-finalized: (get poll-finalized poll-data)
      }
    )
    
    (ok true)
  )
)

;; Data retrieval functions
(define-read-only (get-player-profile (player-address principal))
  (map-get? esports-player-roster player-address)
)

(define-read-only (get-tournament-info (tournament-id uint))
  (map-get? tournament-competition-registry tournament-id)
)

(define-read-only (get-tournament-prize-summary (tournament-id uint))
  (map-get? tournament-prize-ledger tournament-id)
)

(define-read-only (get-player-sponsorship-details (tournament-id uint) (player-address principal))
  (map-get? player-tournament-sponsorships { tournament-id: tournament-id, sponsoring-player: player-address })
)

(define-read-only (get-poll-details (poll-id uint))
  (map-get? guild-governance-polls poll-id)
)

(define-read-only (get-guild-statistics)
  {
    total-players: (var-get total-active-players),
    total-reputation: (var-get total-reputation-points),
    treasury-balance: (var-get guild-treasury-balance),
    next-tournament-id: (var-get next-tournament-id),
    next-poll-id: (var-get next-poll-id)
  }
)

(define-read-only (verify-player-voting-status (player-address principal))
  (match (map-get? esports-player-roster player-address)
    player-data (get active-player-status player-data)
    false
  )
)

(define-read-only (calculate-total-poll-votes (poll-id uint))
  (match (map-get? guild-governance-polls poll-id)
    poll-data (+ (get approval-count poll-data) (get rejection-count poll-data))
    u0
  )
)