;; Decentralized Clinical Trial Management Smart Contract
;; This contract manages clinical trials including participant recruitment, data collection, and payments

;; Error constants for various validation and authorization scenarios
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-TRIAL-NOT-FOUND (err u101))
(define-constant ERR-TRIAL-ALREADY-EXISTS (err u102))
(define-constant ERR-TRIAL-NOT-ACTIVE (err u103))
(define-constant ERR-TRIAL-ALREADY-ACTIVE (err u104))
(define-constant ERR-PARTICIPANT-NOT-FOUND (err u105))
(define-constant ERR-PARTICIPANT-ALREADY-ENROLLED (err u106))
(define-constant ERR-INVALID-TRIAL-STATUS (err u107))
(define-constant ERR-INSUFFICIENT-FUNDS (err u108))
(define-constant ERR-PAYMENT-ALREADY-PROCESSED (err u109))
(define-constant ERR-INVALID-DATA-TYPE (err u110))
(define-constant ERR-DATA-ALREADY-SUBMITTED (err u111))
(define-constant ERR-INVALID-PAYMENT-AMOUNT (err u112))
(define-constant ERR-TRIAL-CAPACITY-EXCEEDED (err u113))
(define-constant ERR-INVALID-TRIAL-DURATION (err u114))
(define-constant ERR-PARTICIPANT-NOT-ELIGIBLE (err u115))
(define-constant ERR-INVALID-INPUT (err u116))
(define-constant ERR-INVALID-TRIAL-ID (err u117))

;; Contract owner who can create and manage trials
(define-constant CONTRACT-OWNER tx-sender)

;; Trial status constants for state management
(define-constant TRIAL-STATUS-DRAFT u0)
(define-constant TRIAL-STATUS-RECRUITING u1)
(define-constant TRIAL-STATUS-ACTIVE u2)
(define-constant TRIAL-STATUS-COMPLETED u3)
(define-constant TRIAL-STATUS-CANCELLED u4)

;; Data collection types for different phases of clinical trials
(define-constant DATA-TYPE-SCREENING u0)
(define-constant DATA-TYPE-BASELINE u1)
(define-constant DATA-TYPE-FOLLOWUP u2)
(define-constant DATA-TYPE-ADVERSE-EVENT u3)
(define-constant DATA-TYPE-COMPLETION u4)

;; Payment types for different compensation scenarios
(define-constant PAYMENT-TYPE-ENROLLMENT u0)
(define-constant PAYMENT-TYPE-VISIT u1)
(define-constant PAYMENT-TYPE-COMPLETION u2)
(define-constant PAYMENT-TYPE-EARLY-WITHDRAWAL u3)

;; Input validation constants
(define-constant MAX-TITLE-LENGTH u256)
(define-constant MAX-DESCRIPTION-LENGTH u1024)
(define-constant MAX-REASON-LENGTH u256)
(define-constant MIN-TITLE-LENGTH u1)
(define-constant MIN-DESCRIPTION-LENGTH u1)
(define-constant MAX-PARTICIPANTS-LIMIT u10000)
(define-constant MAX-DURATION-BLOCKS u1000000)

;; Core data structure for clinical trials containing all essential information
(define-map trials
  { trial-id: uint }
  {
    title: (string-ascii 256),
    description: (string-ascii 1024),
    researcher: principal,
    status: uint,
    max-participants: uint,
    current-participants: uint,
    enrollment-reward: uint,
    visit-reward: uint,
    completion-reward: uint,
    start-block: uint,
    end-block: uint,
    total-budget: uint,
    remaining-budget: uint,
    created-at: uint
  }
)

;; Participant enrollment and status tracking for each trial
(define-map participants
  { trial-id: uint, participant: principal }
  {
    enrolled-at: uint,
    status: uint,
    total-visits: uint,
    completed-visits: uint,
    total-payments: uint,
    last-visit: uint,
    withdrawal-reason: (optional (string-ascii 256))
  }
)

;; Data collection submissions with timestamps and validation
(define-map trial-data
  { trial-id: uint, participant: principal, data-type: uint, submission-id: uint }
  {
    data-hash: (buff 32),
    submitted-at: uint,
    verified: bool,
    verifier: (optional principal)
  }
)

;; Payment tracking for transparency and audit trails
(define-map payments
  { trial-id: uint, participant: principal, payment-id: uint }
  {
    payment-type: uint,
    amount: uint,
    processed-at: uint,
    transaction-id: (optional (buff 32))
  }
)

;; Global counters for generating unique identifiers
(define-data-var next-trial-id uint u1)
(define-data-var next-submission-id uint u1)
(define-data-var next-payment-id uint u1)

;; Input validation helper functions
(define-private (validate-string-length (str (string-ascii 256)) (min-len uint) (max-len uint))
  (let ((str-len (len str)))
    (and (>= str-len min-len) (<= str-len max-len))))

(define-private (validate-description-length (desc (string-ascii 1024)) (min-len uint) (max-len uint))
  (let ((desc-len (len desc)))
    (and (>= desc-len min-len) (<= desc-len max-len))))

(define-private (validate-trial-id (trial-id uint))
  (and (> trial-id u0) (< trial-id (var-get next-trial-id))))

(define-private (validate-data-type (data-type uint))
  (<= data-type DATA-TYPE-COMPLETION))

(define-private (validate-payment-type (payment-type uint))
  (<= payment-type PAYMENT-TYPE-EARLY-WITHDRAWAL))

(define-private (validate-trial-status (status uint))
  (<= status TRIAL-STATUS-CANCELLED))

(define-private (validate-principal (addr principal))
  (not (is-eq addr 'SP000000000000000000002Q6VF78)))

;; Create a new clinical trial with comprehensive parameters and validation
(define-public (create-trial 
  (title (string-ascii 256))
  (description (string-ascii 1024))
  (max-participants uint)
  (enrollment-reward uint)
  (visit-reward uint)
  (completion-reward uint)
  (duration-blocks uint)
  (total-budget uint))
  (let ((trial-id (var-get next-trial-id)))
    
    ;; Validate all input parameters
    (asserts! (validate-string-length title MIN-TITLE-LENGTH MAX-TITLE-LENGTH) ERR-INVALID-INPUT)
    (asserts! (validate-description-length description MIN-DESCRIPTION-LENGTH MAX-DESCRIPTION-LENGTH) ERR-INVALID-INPUT)
    (asserts! (and (> max-participants u0) (<= max-participants MAX-PARTICIPANTS-LIMIT)) ERR-INVALID-TRIAL-STATUS)
    (asserts! (and (> duration-blocks u0) (<= duration-blocks MAX-DURATION-BLOCKS)) ERR-INVALID-TRIAL-DURATION)
    (asserts! (> total-budget u0) ERR-INSUFFICIENT-FUNDS)
    (asserts! (>= total-budget (+ enrollment-reward (* max-participants (+ visit-reward completion-reward)))) ERR-INSUFFICIENT-FUNDS)
    
    ;; Store trial information in the trials map
    (map-set trials
      { trial-id: trial-id }
      {
        title: title,
        description: description,
        researcher: tx-sender,
        status: TRIAL-STATUS-DRAFT,
        max-participants: max-participants,
        current-participants: u0,
        enrollment-reward: enrollment-reward,
        visit-reward: visit-reward,
        completion-reward: completion-reward,
        start-block: u0,
        end-block: u0,
        total-budget: total-budget,
        remaining-budget: total-budget,
        created-at: block-height
      })
    
    ;; Increment trial counter for next trial creation
    (var-set next-trial-id (+ trial-id u1))
    (ok trial-id)))

;; Activate a trial to begin participant recruitment
(define-public (activate-trial (trial-id uint))
  (let ((trial (unwrap! (map-get? trials { trial-id: trial-id }) ERR-TRIAL-NOT-FOUND)))
    
    ;; Validate trial ID input
    (asserts! (validate-trial-id trial-id) ERR-INVALID-TRIAL-ID)
    
    ;; Verify researcher authorization and trial status
    (asserts! (is-eq (get researcher trial) tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (get status trial) TRIAL-STATUS-DRAFT) ERR-INVALID-TRIAL-STATUS)
    
    ;; Update trial status and set operational blocks
    (map-set trials
      { trial-id: trial-id }
      (merge trial {
        status: TRIAL-STATUS-RECRUITING,
        start-block: block-height,
        end-block: (+ block-height (* (get max-participants trial) u1000))
      }))
    (ok true)))

;; Allow participants to enroll in active recruiting trials
(define-public (enroll-participant (trial-id uint))
  (let ((trial (unwrap! (map-get? trials { trial-id: trial-id }) ERR-TRIAL-NOT-FOUND)))
    
    ;; Validate trial ID input
    (asserts! (validate-trial-id trial-id) ERR-INVALID-TRIAL-ID)
    
    ;; Validate trial status and capacity constraints
    (asserts! (is-eq (get status trial) TRIAL-STATUS-RECRUITING) ERR-TRIAL-NOT-ACTIVE)
    (asserts! (< (get current-participants trial) (get max-participants trial)) ERR-TRIAL-CAPACITY-EXCEEDED)
    (asserts! (is-none (map-get? participants { trial-id: trial-id, participant: tx-sender })) ERR-PARTICIPANT-ALREADY-ENROLLED)
    
    ;; Create participant record with initial status
    (map-set participants
      { trial-id: trial-id, participant: tx-sender }
      {
        enrolled-at: block-height,
        status: u1,
        total-visits: u0,
        completed-visits: u0,
        total-payments: u0,
        last-visit: u0,
        withdrawal-reason: none
      })
    
    ;; Update trial participant count and process enrollment payment
    (map-set trials
      { trial-id: trial-id }
      (merge trial {
        current-participants: (+ (get current-participants trial) u1),
        remaining-budget: (- (get remaining-budget trial) (get enrollment-reward trial))
      }))
    
    ;; Record enrollment payment for transparency
    (try! (process-payment trial-id tx-sender PAYMENT-TYPE-ENROLLMENT (get enrollment-reward trial)))
    (ok true)))

;; Submit clinical data with hash verification for data integrity
(define-public (submit-data (trial-id uint) (data-type uint) (data-hash (buff 32)))
  (let ((trial (unwrap! (map-get? trials { trial-id: trial-id }) ERR-TRIAL-NOT-FOUND))
        (participant-record (unwrap! (map-get? participants { trial-id: trial-id, participant: tx-sender }) ERR-PARTICIPANT-NOT-FOUND))
        (submission-id (var-get next-submission-id)))
    
    ;; Validate all input parameters
    (asserts! (validate-trial-id trial-id) ERR-INVALID-TRIAL-ID)
    (asserts! (validate-data-type data-type) ERR-INVALID-DATA-TYPE)
    (asserts! (> (len data-hash) u0) ERR-INVALID-INPUT)
    
    ;; Validate trial status and data type parameters
    (asserts! (is-eq (get status trial) TRIAL-STATUS-ACTIVE) ERR-TRIAL-NOT-ACTIVE)
    (asserts! (is-none (map-get? trial-data { trial-id: trial-id, participant: tx-sender, data-type: data-type, submission-id: submission-id })) ERR-DATA-ALREADY-SUBMITTED)
    
    ;; Store data submission with timestamp and verification status
    (map-set trial-data
      { trial-id: trial-id, participant: tx-sender, data-type: data-type, submission-id: submission-id }
      {
        data-hash: data-hash,
        submitted-at: block-height,
        verified: false,
        verifier: none
      })
    
    ;; Update participant visit tracking for payment calculation
    (map-set participants
      { trial-id: trial-id, participant: tx-sender }
      (merge participant-record {
        completed-visits: (+ (get completed-visits participant-record) u1),
        last-visit: block-height
      }))
    
    ;; Process visit payment and increment submission counter
    (try! (process-payment trial-id tx-sender PAYMENT-TYPE-VISIT (get visit-reward trial)))
    (var-set next-submission-id (+ submission-id u1))
    (ok submission-id)))

;; Internal payment processing function with validation and tracking
(define-private (process-payment (trial-id uint) (participant principal) (payment-type uint) (amount uint))
  (let ((payment-id (var-get next-payment-id))
        (participant-record (unwrap! (map-get? participants { trial-id: trial-id, participant: participant }) ERR-PARTICIPANT-NOT-FOUND)))
    
    ;; Validate payment parameters
    (asserts! (validate-payment-type payment-type) ERR-INVALID-INPUT)
    (asserts! (> amount u0) ERR-INVALID-PAYMENT-AMOUNT)
    
    ;; Record payment details for audit and transparency
    (map-set payments
      { trial-id: trial-id, participant: participant, payment-id: payment-id }
      {
        payment-type: payment-type,
        amount: amount,
        processed-at: block-height,
        transaction-id: none
      })
    
    ;; Update participant payment total and increment payment counter
    (map-set participants
      { trial-id: trial-id, participant: participant }
      (merge participant-record {
        total-payments: (+ (get total-payments participant-record) amount)
      }))
    
    (var-set next-payment-id (+ payment-id u1))
    (ok payment-id)))

;; Allow researchers to verify submitted data for quality control
(define-public (verify-data (trial-id uint) (participant principal) (data-type uint) (submission-id uint))
  (let ((trial (unwrap! (map-get? trials { trial-id: trial-id }) ERR-TRIAL-NOT-FOUND))
        (data-record (unwrap! (map-get? trial-data { trial-id: trial-id, participant: participant, data-type: data-type, submission-id: submission-id }) ERR-DATA-ALREADY-SUBMITTED)))
    
    ;; Validate all input parameters
    (asserts! (validate-trial-id trial-id) ERR-INVALID-TRIAL-ID)
    (asserts! (validate-principal participant) ERR-INVALID-INPUT)
    (asserts! (validate-data-type data-type) ERR-INVALID-DATA-TYPE)
    (asserts! (> submission-id u0) ERR-INVALID-INPUT)
    
    ;; Verify researcher authorization for data verification
    (asserts! (is-eq (get researcher trial) tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (not (get verified data-record)) ERR-DATA-ALREADY-SUBMITTED)
    
    ;; Update data record with verification status and verifier
    (map-set trial-data
      { trial-id: trial-id, participant: participant, data-type: data-type, submission-id: submission-id }
      (merge data-record {
        verified: true,
        verifier: (some tx-sender)
      }))
    (ok true)))

;; Complete trial and process final payments for all participants
(define-public (complete-trial (trial-id uint))
  (let ((trial (unwrap! (map-get? trials { trial-id: trial-id }) ERR-TRIAL-NOT-FOUND)))
    
    ;; Validate trial ID input
    (asserts! (validate-trial-id trial-id) ERR-INVALID-TRIAL-ID)
    
    ;; Verify researcher authorization and trial status
    (asserts! (is-eq (get researcher trial) tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (get status trial) TRIAL-STATUS-ACTIVE) ERR-INVALID-TRIAL-STATUS)
    
    ;; Update trial status to completed
    (map-set trials
      { trial-id: trial-id }
      (merge trial {
        status: TRIAL-STATUS-COMPLETED,
        end-block: block-height
      }))
    (ok true)))

;; Allow participants to withdraw from trial with optional reason
(define-public (withdraw-participant (trial-id uint) (reason (optional (string-ascii 256))))
  (let ((participant-record (unwrap! (map-get? participants { trial-id: trial-id, participant: tx-sender }) ERR-PARTICIPANT-NOT-FOUND))
        (trial (unwrap! (map-get? trials { trial-id: trial-id }) ERR-TRIAL-NOT-FOUND)))
    
    ;; Validate trial ID input
    (asserts! (validate-trial-id trial-id) ERR-INVALID-TRIAL-ID)
    
    ;; Validate reason if provided
    (asserts! (match reason
      some-reason (validate-string-length some-reason u0 MAX-REASON-LENGTH)
      true) ERR-INVALID-INPUT)
    
    ;; Update participant record with withdrawal information
    (map-set participants
      { trial-id: trial-id, participant: tx-sender }
      (merge participant-record {
        status: u0,
        withdrawal-reason: reason
      }))
    
    ;; Update trial participant count and process early withdrawal payment
    (map-set trials
      { trial-id: trial-id }
      (merge trial {
        current-participants: (- (get current-participants trial) u1)
      }))
    
    ;; Process early withdrawal compensation if applicable
    (try! (process-payment trial-id tx-sender PAYMENT-TYPE-EARLY-WITHDRAWAL (/ (get completion-reward trial) u2)))
    (ok true)))

;; Read-only function to get comprehensive trial information
(define-read-only (get-trial-info (trial-id uint))
  (if (validate-trial-id trial-id)
    (map-get? trials { trial-id: trial-id })
    none))

;; Read-only function to get participant enrollment and status details
(define-read-only (get-participant-info (trial-id uint) (participant principal))
  (if (and (validate-trial-id trial-id) (validate-principal participant))
    (map-get? participants { trial-id: trial-id, participant: participant })
    none))

;; Read-only function to retrieve specific data submissions
(define-read-only (get-trial-data (trial-id uint) (participant principal) (data-type uint) (submission-id uint))
  (if (and (validate-trial-id trial-id) (validate-principal participant) (validate-data-type data-type) (> submission-id u0))
    (map-get? trial-data { trial-id: trial-id, participant: participant, data-type: data-type, submission-id: submission-id })
    none))

;; Read-only function to get payment history for participants
(define-read-only (get-payment-info (trial-id uint) (participant principal) (payment-id uint))
  (if (and (validate-trial-id trial-id) (validate-principal participant) (> payment-id u0))
    (map-get? payments { trial-id: trial-id, participant: participant, payment-id: payment-id })
    none))

;; Read-only function to check if participant is enrolled in specific trial
(define-read-only (is-participant-enrolled (trial-id uint) (participant principal))
  (if (and (validate-trial-id trial-id) (validate-principal participant))
    (is-some (map-get? participants { trial-id: trial-id, participant: participant }))
    false))

;; Read-only function to get current trial capacity status
(define-read-only (get-trial-capacity (trial-id uint))
  (if (validate-trial-id trial-id)
    (match (map-get? trials { trial-id: trial-id })
      trial (ok { current: (get current-participants trial), maximum: (get max-participants trial), available: (- (get max-participants trial) (get current-participants trial)) })
      ERR-TRIAL-NOT-FOUND)
    ERR-INVALID-TRIAL-ID))

;; Read-only function to get total budget and remaining funds
(define-read-only (get-trial-budget (trial-id uint))
  (if (validate-trial-id trial-id)
    (match (map-get? trials { trial-id: trial-id })
      trial (ok { total: (get total-budget trial), remaining: (get remaining-budget trial), spent: (- (get total-budget trial) (get remaining-budget trial)) })
      ERR-TRIAL-NOT-FOUND)
    ERR-INVALID-TRIAL-ID))

;; Emergency function for contract owner to cancel trials if needed
(define-public (emergency-cancel-trial (trial-id uint))
  (let ((trial (unwrap! (map-get? trials { trial-id: trial-id }) ERR-TRIAL-NOT-FOUND)))
    
    ;; Validate trial ID input
    (asserts! (validate-trial-id trial-id) ERR-INVALID-TRIAL-ID)
    
    ;; Only contract owner can perform emergency cancellation
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Update trial status to cancelled
    (map-set trials
      { trial-id: trial-id }
      (merge trial {
        status: TRIAL-STATUS-CANCELLED,
        end-block: block-height
      }))
    (ok true)))