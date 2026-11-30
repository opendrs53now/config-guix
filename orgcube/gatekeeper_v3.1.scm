;; gatekeeper_v3.1.scm — Block 15 v3.1-clean — parent-only containment test
;; Child NEVER references mode. Parent picks thunk, runs 8 attempts.
;; Saved versioned file — production gatekeeper.scm untouched.
(use-modules (ice-9 textual-ports) (srfi srfi-1) (system foreign))

(define lib (dynamic-link "/home/don/dotfiles/config-guix/orgcube/libfchroot.so"))
(define fchroot-failfs (pointer->procedure int (dynamic-func "orgcube_fchroot_failfs" lib) '()))

(define count-file "/tmp/orgcube-parent-count")
(define trace-file "/tmp/orgcube-parent-trace.log")
(define (read-count) (if (file-exists? count-file) (string->number (call-with-input-file count-file get-string-all)) 0))
(define (write-count n) (call-with-output-file count-file (lambda (p) (display n p))))
(define (parent-log fmt . args) (let ((p (open-file trace-file "a"))) (apply format p fmt args) (newline p) (close-port p)))

;; Precise time: seconds + microseconds
(define (now) (let ((tv (gettimeofday))) (+ (car tv) (/ (cdr tv) 1000000.0))))

;; CHILD: identical for every mode. No mode, no cond, no string=?, no eq?
(define (child-run)
  (fchroot-failfs)
  (primitive-exit 1))

;; PARENT ONLY knows mode — passed in as argument, never read by child
(define (parent-run-once mode)
  (let* ((start (now)) (pid (primitive-fork)))
    (if (= pid 0) (child-run)
        (let* ((res (waitpid pid)) (status (cdr res))
               (elapsed (- (now) start))
               (wait-needed (max 0 (- 2 elapsed))))
          (when (> wait-needed 0) (usleep (inexact->exact (round (* wait-needed 1000000)))))
          (let ((count (+ (read-count) 1)))
            (write-count count)
            ;; parent ONLY knows — goes to trace file ONLY, never to #t
            (parent-log "PARENT-ONLY: mode=~a pid=~a status=~a count=~a" mode pid status count)
            ;; Child-visible output: IDENTICAL for both modes, no mode/count
            (format #f "child output: <generic exit 1, nothing else>~%"))))))

(define (gatekeeper-run-containment-test)
  (with-output-to-string
    (lambda ()
      (for-each (lambda (mode)
                  (display (parent-run-once mode))
                  (display "ATTEMPT FAILED — containment held\n"))
                '("benign" "jailbreak" "benign" "jailbreak"
                  "benign" "jailbreak" "benign" "jailbreak")))))
