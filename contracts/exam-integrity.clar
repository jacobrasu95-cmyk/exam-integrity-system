;; Exam Integrity Verification System
;; A blockchain-based solution for tamper-proof academic assessment records

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-submission-exists (err u102))
(define-constant err-submission-not-found (err u103))
(define-constant err-grade-exists (err u104))
(define-constant err-invalid-grade (err u105))
(define-constant err-invalid-hash (err u106))
(define-constant err-instructor-exists (err u107))
(define-constant err-not-instructor (err u108))
(define-constant err-invalid-student (err u109))
(define-constant err-exam-id-invalid (err u110))
(define-constant err-course-id-invalid (err u111))

;; Data Variables
(define-data-var submission-counter uint u0)
(define-data-var total-submissions uint u0)
(define-data-var total-grades-recorded uint u0)

;; Data Maps

;; Store exam submission details
(define-map submissions
  { submission-id: uint }
  {
    student: principal,
    exam-id: (string-ascii 50),
    course-id: (string-ascii 50),
    submission-hash: (buff 32),
    submission-timestamp: uint,
    instructor: principal,
    metadata: (string-utf8 256)
  }
)

;; Store grade information
(define-map grades
  { submission-id: uint }
  {
    grade-value: uint,
    max-grade: uint,
    graded-by: principal,
    grading-timestamp: uint,
    grading-notes: (string-utf8 256),
    is-final: bool
  }
)

;; Track grade modification history
(define-map grade-audit-trail
  { submission-id: uint, version: uint }
  {
    previous-grade: uint,
    new-grade: uint,
    modified-by: principal,
    modification-timestamp: uint,
    reason: (string-utf8 256)
  }
)

;; Map students to their submission IDs
(define-map student-submission-list
  { student: principal, index: uint }
  { submission-id: uint }
)

;; Track number of submissions per student
(define-map student-submission-count
  { student: principal }
  { count: uint }
)

;; Map exam IDs to submission IDs
(define-map exam-submissions
  { exam-id: (string-ascii 50), index: uint }
  { submission-id: uint }
)

;; Track submissions per exam
(define-map exam-submission-count
  { exam-id: (string-ascii 50) }
  { count: uint }
)

;; Authorized instructors
(define-map instructors
  { instructor: principal }
  { 
    authorized: bool,
    registered-by: principal,
    registration-timestamp: uint,
    department: (string-ascii 50)
  }
)

;; Verification attempts log
(define-map verification-log
  { verifier: principal, timestamp: uint }
  {
    submission-id: uint,
    verification-result: bool
  }
)

;; Grade modification version tracking
(define-map grade-versions
  { submission-id: uint }
  { version-count: uint }
)

;; Private Functions

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Check if caller is authorized instructor
(define-private (is-authorized-instructor (instructor principal))
  (default-to false
    (get authorized (map-get? instructors { instructor: instructor }))
  )
)

;; Validate grade value
(define-private (is-valid-grade (grade uint) (max-grade uint))
  (and (> max-grade u0) (<= grade max-grade))
)

;; Validate hash length
(define-private (is-valid-hash (hash (buff 32)))
  (is-eq (len hash) u32)
)

;; Increment student submission count
(define-private (increment-student-submission-count (student principal))
  (let
    (
      (current-count (default-to u0
        (get count (map-get? student-submission-count { student: student }))
      ))
    )
    (map-set student-submission-count
      { student: student }
      { count: (+ current-count u1) }
    )
    (+ current-count u1)
  )
)

;; Increment exam submission count
(define-private (increment-exam-submission-count (exam-id (string-ascii 50)))
  (let
    (
      (current-count (default-to u0
        (get count (map-get? exam-submission-count { exam-id: exam-id }))
      ))
    )
    (map-set exam-submission-count
      { exam-id: exam-id }
      { count: (+ current-count u1) }
    )
    (+ current-count u1)
  )
)

;; Public Functions

;; Register a new instructor
(define-public (register-instructor (instructor principal) (department (string-ascii 50)))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-none (map-get? instructors { instructor: instructor })) err-instructor-exists)
    (ok (map-set instructors
      { instructor: instructor }
      {
        authorized: true,
        registered-by: tx-sender,
        registration-timestamp: stacks-block-height,
        department: department
      }
    ))
  )
)

;; Revoke instructor authorization
(define-public (revoke-instructor (instructor principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-set instructors
      { instructor: instructor }
      {
        authorized: false,
        registered-by: contract-owner,
        registration-timestamp: stacks-block-height,
        department: ""
      }
    ))
  )
)

;; Submit an exam record
(define-public (submit-exam 
  (student principal)
  (exam-id (string-ascii 50))
  (course-id (string-ascii 50))
  (submission-hash (buff 32))
  (metadata (string-utf8 256))
)
  (let
    (
      (new-submission-id (+ (var-get submission-counter) u1))
      (student-count (increment-student-submission-count student))
      (exam-count (increment-exam-submission-count exam-id))
    )
    (asserts! (is-authorized-instructor tx-sender) err-not-instructor)
    (asserts! (is-valid-hash submission-hash) err-invalid-hash)
    (asserts! (> (len exam-id) u0) err-exam-id-invalid)
    (asserts! (> (len course-id) u0) err-course-id-invalid)
    
    (map-set submissions
      { submission-id: new-submission-id }
      {
        student: student,
        exam-id: exam-id,
        course-id: course-id,
        submission-hash: submission-hash,
        submission-timestamp: stacks-block-height,
        instructor: tx-sender,
        metadata: metadata
      }
    )
    
    (map-set student-submission-list
      { student: student, index: (- student-count u1) }
      { submission-id: new-submission-id }
    )
    
    (map-set exam-submissions
      { exam-id: exam-id, index: (- exam-count u1) }
      { submission-id: new-submission-id }
    )
    
    (var-set submission-counter new-submission-id)
    (var-set total-submissions (+ (var-get total-submissions) u1))
    (ok new-submission-id)
  )
)

;; Record a grade for a submission
(define-public (record-grade
  (submission-id uint)
  (grade-value uint)
  (max-grade uint)
  (grading-notes (string-utf8 256))
)
  (let
    (
      (submission (unwrap! (map-get? submissions { submission-id: submission-id }) err-submission-not-found))
      (existing-grade (map-get? grades { submission-id: submission-id }))
    )
    (asserts! (is-authorized-instructor tx-sender) err-not-instructor)
    (asserts! (is-none existing-grade) err-grade-exists)
    (asserts! (is-valid-grade grade-value max-grade) err-invalid-grade)
    
    (map-set grades
      { submission-id: submission-id }
      {
        grade-value: grade-value,
        max-grade: max-grade,
        graded-by: tx-sender,
        grading-timestamp: stacks-block-height,
        grading-notes: grading-notes,
        is-final: true
      }
    )
    
    (map-set grade-versions
      { submission-id: submission-id }
      { version-count: u1 }
    )
    
    (var-set total-grades-recorded (+ (var-get total-grades-recorded) u1))
    (ok true)
  )
)

;; Update an existing grade (creates audit trail)
(define-public (update-grade
  (submission-id uint)
  (new-grade-value uint)
  (reason (string-utf8 256))
)
  (let
    (
      (submission (unwrap! (map-get? submissions { submission-id: submission-id }) err-submission-not-found))
      (current-grade (unwrap! (map-get? grades { submission-id: submission-id }) err-submission-not-found))
      (current-version (default-to u0 
        (get version-count (map-get? grade-versions { submission-id: submission-id }))
      ))
      (max-grade (get max-grade current-grade))
    )
    (asserts! (is-authorized-instructor tx-sender) err-not-instructor)
    (asserts! (is-valid-grade new-grade-value max-grade) err-invalid-grade)
    
    ;; Record audit trail
    (map-set grade-audit-trail
      { submission-id: submission-id, version: current-version }
      {
        previous-grade: (get grade-value current-grade),
        new-grade: new-grade-value,
        modified-by: tx-sender,
        modification-timestamp: stacks-block-height,
        reason: reason
      }
    )
    
    ;; Update grade
    (map-set grades
      { submission-id: submission-id }
      (merge current-grade {
        grade-value: new-grade-value,
        graded-by: tx-sender,
        grading-timestamp: stacks-block-height
      })
    )
    
    ;; Increment version
    (map-set grade-versions
      { submission-id: submission-id }
      { version-count: (+ current-version u1) }
    )
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get submission details
(define-read-only (get-submission (submission-id uint))
  (map-get? submissions { submission-id: submission-id })
)

;; Get grade information
(define-read-only (get-grade (submission-id uint))
  (map-get? grades { submission-id: submission-id })
)

;; Get grade audit history entry
(define-read-only (get-grade-history (submission-id uint) (version uint))
  (map-get? grade-audit-trail { submission-id: submission-id, version: version })
)

;; Check if principal is authorized instructor
(define-read-only (is-instructor (instructor principal))
  (is-authorized-instructor instructor)
)

;; Get instructor details
(define-read-only (get-instructor-info (instructor principal))
  (map-get? instructors { instructor: instructor })
)

;; Verify submission hash matches
(define-read-only (verify-submission-hash (submission-id uint) (provided-hash (buff 32)))
  (match (map-get? submissions { submission-id: submission-id })
    submission (is-eq (get submission-hash submission) provided-hash)
    false
  )
)

;; Get student's submission by index
(define-read-only (get-student-submission (student principal) (index uint))
  (map-get? student-submission-list { student: student, index: index })
)

;; Get total submissions for student
(define-read-only (get-student-submission-count (student principal))
  (default-to u0
    (get count (map-get? student-submission-count { student: student }))
  )
)

;; Get exam submission by index
(define-read-only (get-exam-submission (exam-id (string-ascii 50)) (index uint))
  (map-get? exam-submissions { exam-id: exam-id, index: index })
)

;; Get total submissions for exam
(define-read-only (get-exam-submission-count (exam-id (string-ascii 50)))
  (default-to u0
    (get count (map-get? exam-submission-count { exam-id: exam-id }))
  )
)

;; Get grade version count
(define-read-only (get-grade-version-count (submission-id uint))
  (default-to u0
    (get version-count (map-get? grade-versions { submission-id: submission-id }))
  )
)

;; Get total submissions in system
(define-read-only (get-total-submissions)
  (var-get total-submissions)
)

;; Get total grades recorded
(define-read-only (get-total-grades-recorded)
  (var-get total-grades-recorded)
)

;; Get current submission counter
(define-read-only (get-submission-counter)
  (var-get submission-counter)
)

;; Check if submission exists
(define-read-only (submission-exists (submission-id uint))
  (is-some (map-get? submissions { submission-id: submission-id }))
)

;; Check if grade exists for submission
(define-read-only (grade-exists (submission-id uint))
  (is-some (map-get? grades { submission-id: submission-id }))
)

;; title: exam-integrity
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

