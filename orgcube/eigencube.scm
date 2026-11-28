;; ~/dotfiles/config-guix/orgcube/eigencube.scm -- EIGEN = own, intrinsic
;; Fix Bug 2: eigencube-query searched for the whole prompt verbatim,
;; including trailing "\n" / spaces / multi-line text, so no line ever matched.
;; Now: needle is normalized -> trim, first non-empty line, trim again.
;; If a multi-word phrase finds 0 hits, fall back to its first word.

(define-module (orgcube eigencube)
  #:use-module (ice-9 ftw)
  #:use-module (ice-9 rdelim)
  #:use-module (ice-9 string-fun)
  #:export (eigencube-query %org-dirs eigencube-normalize-query org-files))

;; Live notes + curated archive. Both must be --share'd into the container.
(define %org-dirs
  (filter (lambda (d) (and (string? d) (file-exists? d)))
          (list (getenv "ORGCUBE_DIR")
                "/OrgCube"
                (string-append (or (getenv "HOME") "/home/don") "/OrgCube"))))

(define (org-files)
  (define (org-file? f)
    (and (string-suffix? ".org" f)
         (not (string-prefix? "#" f))
         (not (string-suffix? "~" f))
         (not (string-suffix? ".bak" f))))
  (define (collect-one dir f)
    (let ((full (string-append dir "/" f)))
      (cond
       ((string-prefix? "." f) '())
       ((file-is-directory? full) (collect full))
       ((org-file? f) (list full))
       (else '()))))
  (define (collect dir)
    (if (not (file-exists? dir))
        '()
        (apply append
               (map (lambda (f) (collect-one dir f))
                    (scandir dir
                             (lambda (f) (not (string-prefix? "." f))))))))
  (apply append (map collect %org-dirs)))

(define (grep-org path needle)
  ;; Guard: empty needle must never match everything.
  (if (or (not (string? needle)) (string-null? needle))
      '()
      (call-with-input-file path
        (lambda (port)
          (let loop ((line 1) (hits '()))
            (let ((l (read-line port)))
              (if (eof-object? l)
                  (reverse hits)
                  (loop (+ line 1)
                        (if (string-contains-ci l needle)
                            (cons (list path line (string-trim l)) hits)
                            hits)))))))))

;; --- Bug 2 fix: normalize the query ---
(define (eigencube-normalize-query needle)
  (cond
   ((not (string? needle)) "")
   (else
    ;; 1. Take first non-empty line -- kills "programming\n..." and pasted blocks
    ;; 2. Trim -- kills "programming " / "\tprogramming\n"
    (let* ((lines (string-split needle #\newline))
           (first (let loop ((ls lines))
                    (cond
                     ((null? ls) "")
                     ((string-null? (string-trim (car ls))) (loop (cdr ls)))
                     (else (string-trim (car ls)))))))
      ;; 3. Strip surrounding quotes if client wrapped it: "\"programming\""
      (let ((s first))
        (if (and (>= (string-length s) 2)
                 (char=? (string-ref s 0) #\")
                 (char=? (string-ref s (- (string-length s) 1)) #\"))
            (string-trim (substring s 1 (- (string-length s) 1)))
            s))))))

(define (first-word s)
  (let ((s (string-trim s)))
    (let ((i (string-index s #\space)))
      (if i
          (substring s 0 i)
          s))))

(define (eigencube-query needle)
  (let ((q (eigencube-normalize-query needle)))
    (if (string-null? q)
        '()
        (let ((hits (apply append
                           (map (lambda (f) (grep-org f q))
                                (org-files)))))
          ;; Fallback: "search programming" / "find programming" -> try "search"
          ;; would be wrong, so only fall back to first word if phrase has spaces
          ;; AND the phrase itself found nothing.
          ;; For single-word "programming" this branch never runs.
          (if (and (null? hits) (string-index q #\space))
              (let ((w (first-word q)))
                (if (or (string-null? w) (string=? w q))
                    hits
                    (apply append
                           (map (lambda (f) (grep-org f w))
                                (org-files)))))
              hits)))))
