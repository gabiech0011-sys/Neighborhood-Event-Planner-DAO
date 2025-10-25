(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-EVENT-ENDED (err u104))
(define-constant ERR-EVENT-NOT-STARTED (err u105))
(define-constant ERR-ALREADY-VOTED (err u106))
(define-constant ERR-PROPOSAL-EXPIRED (err u107))
(define-constant ERR-INVALID-AMOUNT (err u108))
(define-constant ERR-NOT-MEMBER (err u109))
(define-constant ERR-VOTING-ENDED (err u110))
(define-constant ERR-ALREADY-REGISTERED (err u111))

(define-constant MIN-PROPOSAL-DEPOSIT u1000000)
(define-constant VOTING-PERIOD u1440)
(define-constant MIN-PARTICIPATION u50)
(define-constant EVENT-DURATION u2880)

(define-data-var next-event-id uint u1)
(define-data-var next-proposal-id uint u1)
(define-data-var treasury-balance uint u0)
(define-data-var total-members uint u0)

(define-map Events
  { event-id: uint }
  {
    title: (string-ascii 64),
    description: (string-ascii 256),
    organizer: principal,
    location: (string-ascii 128),
    start-block: uint,
    end-block: uint,
    max-attendees: uint,
    ticket-price: uint,
    current-attendees: uint,
    status: (string-ascii 16),
    funds-raised: uint,
    created-at: uint
  }
)

(define-map EventAttendees
  { event-id: uint, attendee: principal }
  { registered-at: uint, paid: bool }
)

(define-map Members
  { member: principal }
  {
    joined-at: uint,
    reputation: uint,
    events-organized: uint,
    events-attended: uint,
    is-active: bool
  }
)

(define-map Proposals
  { proposal-id: uint }
  {
    title: (string-ascii 64),
    description: (string-ascii 256),
    proposer: principal,
    amount-requested: uint,
    recipient: principal,
    voting-start: uint,
    voting-end: uint,
    votes-for: uint,
    votes-against: uint,
    executed: bool,
    deposit: uint
  }
)

(define-map ProposalVotes
  { proposal-id: uint, voter: principal }
  { vote: bool, weight: uint }
)

(define-map EventFunds
  { event-id: uint }
  { total-collected: uint, distributed: bool }
)

(define-public (join-dao)
  (let (
    (caller tx-sender)
    (current-block stacks-block-height)
  )
    (match (map-get? Members { member: caller })
      existing-member ERR-ALREADY-EXISTS
      (begin
        (map-set Members
          { member: caller }
          {
            joined-at: current-block,
            reputation: u1,
            events-organized: u0,
            events-attended: u0,
            is-active: true
          }
        )
        (var-set total-members (+ (var-get total-members) u1))
        (ok true)
      )
    )
  )
)

(define-public (create-event (title (string-ascii 64)) (description (string-ascii 256)) (location (string-ascii 128)) (start-offset uint) (max-attendees uint) (ticket-price uint))
  (let (
    (event-id (var-get next-event-id))
    (caller tx-sender)
    (current-block stacks-block-height)
    (start-block (+ current-block start-offset))
    (end-block (+ start-block EVENT-DURATION))
  )
    (asserts! (is-dao-member caller) ERR-NOT-MEMBER)
    (asserts! (> max-attendees u0) ERR-INVALID-AMOUNT)
    (asserts! (> start-offset u0) ERR-INVALID-AMOUNT)
    
    (map-set Events
      { event-id: event-id }
      {
        title: title,
        description: description,
        organizer: caller,
        location: location,
        start-block: start-block,
        end-block: end-block,
        max-attendees: max-attendees,
        ticket-price: ticket-price,
        current-attendees: u0,
        status: "upcoming",
        funds-raised: u0,
        created-at: current-block
      }
    )
    
    (map-set EventFunds
      { event-id: event-id }
      { total-collected: u0, distributed: false }
    )
    
    (var-set next-event-id (+ event-id u1))
    
    (match (map-get? Members { member: caller })
      member-data
      (map-set Members
        { member: caller }
        (merge member-data { events-organized: (+ (get events-organized member-data) u1) })
      )
      false
    )
    
    (ok event-id)
  )
)

(define-public (register-for-event (event-id uint))
  (let (
    (caller tx-sender)
    (current-block stacks-block-height)
  )
    (match (map-get? Events { event-id: event-id })
      event-data
      (begin
        (asserts! (is-dao-member caller) ERR-NOT-MEMBER)
        (asserts! (< current-block (get start-block event-data)) ERR-EVENT-NOT-STARTED)
        (asserts! (< (get current-attendees event-data) (get max-attendees event-data)) ERR-INVALID-AMOUNT)
        (asserts! (is-none (map-get? EventAttendees { event-id: event-id, attendee: caller })) ERR-ALREADY-REGISTERED)
        
        (if (> (get ticket-price event-data) u0)
          (begin
            (try! (stx-transfer? (get ticket-price event-data) caller (as-contract tx-sender)))
            (map-set EventAttendees
              { event-id: event-id, attendee: caller }
              { registered-at: current-block, paid: true }
            )
            
            (map-set EventFunds
              { event-id: event-id }
              (merge 
                (default-to { total-collected: u0, distributed: false } (map-get? EventFunds { event-id: event-id }))
                { total-collected: (+ (get ticket-price event-data) 
                    (get total-collected (default-to { total-collected: u0, distributed: false } (map-get? EventFunds { event-id: event-id }))))
                }
              )
            )
          )
          (map-set EventAttendees
            { event-id: event-id, attendee: caller }
            { registered-at: current-block, paid: false }
          )
        )
        
        (map-set Events
          { event-id: event-id }
          (merge event-data { current-attendees: (+ (get current-attendees event-data) u1) })
        )
        
        (match (map-get? Members { member: caller })
          member-data
          (map-set Members
            { member: caller }
            (merge member-data { events-attended: (+ (get events-attended member-data) u1), reputation: (+ (get reputation member-data) u1) })
          )
          false
        )
        
        (ok true)
      )
      ERR-NOT-FOUND
    )
  )
)

(define-public (create-proposal (title (string-ascii 64)) (description (string-ascii 256)) (amount uint) (recipient principal))
  (let (
    (proposal-id (var-get next-proposal-id))
    (caller tx-sender)
    (current-block stacks-block-height)
    (voting-end (+ current-block VOTING-PERIOD))
  )
    (asserts! (is-dao-member caller) ERR-NOT-MEMBER)
    (asserts! (>= amount u1) ERR-INVALID-AMOUNT)
    
    (try! (stx-transfer? MIN-PROPOSAL-DEPOSIT caller (as-contract tx-sender)))
    
    (map-set Proposals
      { proposal-id: proposal-id }
      {
        title: title,
        description: description,
        proposer: caller,
        amount-requested: amount,
        recipient: recipient,
        voting-start: current-block,
        voting-end: voting-end,
        votes-for: u0,
        votes-against: u0,
        executed: false,
        deposit: MIN-PROPOSAL-DEPOSIT
      }
    )
    
    (var-set next-proposal-id (+ proposal-id u1))
    (ok proposal-id)
  )
)

(define-public (vote-on-proposal (proposal-id uint) (support bool))
  (let (
    (caller tx-sender)
    (current-block stacks-block-height)
  )
    (match (map-get? Proposals { proposal-id: proposal-id })
      proposal-data
      (begin
        (asserts! (is-dao-member caller) ERR-NOT-MEMBER)
        (asserts! (<= current-block (get voting-end proposal-data)) ERR-VOTING-ENDED)
        (asserts! (is-none (map-get? ProposalVotes { proposal-id: proposal-id, voter: caller })) ERR-ALREADY-VOTED)
        
        (let (
          (voter-weight (get-member-voting-weight caller))
          (new-votes-for (if support (+ (get votes-for proposal-data) voter-weight) (get votes-for proposal-data)))
          (new-votes-against (if support (get votes-against proposal-data) (+ (get votes-against proposal-data) voter-weight)))
        )
          (map-set ProposalVotes
            { proposal-id: proposal-id, voter: caller }
            { vote: support, weight: voter-weight }
          )
          
          (map-set Proposals
            { proposal-id: proposal-id }
            (merge proposal-data { votes-for: new-votes-for, votes-against: new-votes-against })
          )
          
          (ok true)
        )
      )
      ERR-NOT-FOUND
    )
  )
)

(define-public (execute-proposal (proposal-id uint))
  (let (
    (current-block stacks-block-height)
  )
    (match (map-get? Proposals { proposal-id: proposal-id })
      proposal-data
      (begin
        (asserts! (> current-block (get voting-end proposal-data)) ERR-VOTING-ENDED)
        (asserts! (not (get executed proposal-data)) ERR-ALREADY-EXISTS)
        
        (let (
          (total-votes (+ (get votes-for proposal-data) (get votes-against proposal-data)))
          (participation-rate (* (/ total-votes (var-get total-members)) u100))
          (proposal-passed (and 
            (>= participation-rate MIN-PARTICIPATION)
            (> (get votes-for proposal-data) (get votes-against proposal-data))
          ))
        )
          (map-set Proposals
            { proposal-id: proposal-id }
            (merge proposal-data { executed: true })
          )
          
          (if proposal-passed
            (begin
              (try! (as-contract (stx-transfer? (get amount-requested proposal-data) tx-sender (get recipient proposal-data))))
              (try! (as-contract (stx-transfer? (get deposit proposal-data) tx-sender (get proposer proposal-data))))
              (ok true)
            )
            (ok false)
          )
        )
      )
      ERR-NOT-FOUND
    )
  )
)

(define-public (update-event-status (event-id uint) (new-status (string-ascii 16)))
  (match (map-get? Events { event-id: event-id })
    event-data
    (begin
      (asserts! (or (is-eq tx-sender (get organizer event-data)) (is-eq tx-sender CONTRACT-OWNER)) ERR-OWNER-ONLY)
      (map-set Events
        { event-id: event-id }
        (merge event-data { status: new-status })
      )
      (ok true)
    )
    ERR-NOT-FOUND
  )
)

(define-read-only (get-event (event-id uint))
  (map-get? Events { event-id: event-id })
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? Proposals { proposal-id: proposal-id })
)

(define-read-only (get-member-info (member principal))
  (map-get? Members { member: member })
)

(define-read-only (is-dao-member (member principal))
  (match (map-get? Members { member: member })
    member-data (get is-active member-data)
    false
  )
)

(define-read-only (get-member-voting-weight (member principal))
  (match (map-get? Members { member: member })
    member-data (+ u1 (/ (get reputation member-data) u10))
    u0
  )
)

(define-read-only (is-registered-for-event (event-id uint) (attendee principal))
  (is-some (map-get? EventAttendees { event-id: event-id, attendee: attendee }))
)

(define-read-only (get-dao-stats)
  {
    total-members: (var-get total-members),
    total-events: (- (var-get next-event-id) u1),
    total-proposals: (- (var-get next-proposal-id) u1),
    treasury-balance: (var-get treasury-balance)
  }
)

(define-read-only (get-event-funds (event-id uint))
  (map-get? EventFunds { event-id: event-id })
)

(define-read-only (has-voted-on-proposal (proposal-id uint) (voter principal))
  (is-some (map-get? ProposalVotes { proposal-id: proposal-id, voter: voter }))
)

(define-read-only (get-current-block)
  stacks-block-height
)

(define-read-only (calculate-proposal-result (proposal-id uint))
  (match (map-get? Proposals { proposal-id: proposal-id })
    proposal-data
    (let (
      (total-votes (+ (get votes-for proposal-data) (get votes-against proposal-data)))
      (participation-rate (* (/ total-votes (var-get total-members)) u100))
    )
      {
        participation-rate: participation-rate,
        votes-for: (get votes-for proposal-data),
        votes-against: (get votes-against proposal-data),
        passed: (and 
          (>= participation-rate MIN-PARTICIPATION)
          (> (get votes-for proposal-data) (get votes-against proposal-data))
        )
      }
    )
    { participation-rate: u0, votes-for: u0, votes-against: u0, passed: false }
  )
)
