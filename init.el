;;; -*- lexical-binding: t; -*-
;;; init.el --- Polaris init - Guix 22.5 + λ 
(require 'package)
(require 'dired-x)
(add-to-list 'package-archives '("melpa" . "https://melpa.org/packages/") t)
(package-initialize)

(setq gc-cons-threshold (* 16 1024 1024))
(setq inhibit-startup-screen t)
(show-paren-mode 1)
(setq org-src-fontify-natively t)
(setq org-src-tab-acts-natively t)
(setq x-select-enable-clipboard t x-select-enable-primary t save-interactivity-history t)
(setq select-enable-clipboard t select-enable-primary nil)
(cua-mode 0)
(global-set-key (kbd "C-c c") 'org-capture)
(global-set-key [mouse-2] 'x-yank)

(require 'ox-latex)
(setq org-latex-compiler "xelatex")
(setq org-latex-pdf-process
      '("xelatex -interaction nonstopmode -output-directory %o %f"
        "xelatex -interaction nonstopmode -output-directory %o %f"))
(setq org-latex-default-packages-alist
      '(("" "fontspec" t) ("" "graphicx" t) ("" "longtable" nil) ("" "wrapfig" nil) ("" "rotating" nil) ("normalem" "ulem" t) ("" "amsmath" t) ("" "amssymb" t) ("" "capt-of" nil) ("" "hyperref" nil)))
(add-to-list 'org-latex-packages-alist '("" "xunicode" t))
(setq org-latex-classes
      '(("article"
         "\\documentclass[11pt]{article}\n\\usepackage{fontspec}\n\\setmainfont{DejaVu Sans}\n\\setmonofont{DejaVu Sans Mono}\n[NO-DEFAULT-PACKAGES]\n[PACKAGES]\n[EXTRA]"
         ("\\section{%s}" . "\\section*{%s}")
         ("\\subsection{%s}" . "\\subsection*{%s}")
         ("\\subsubsection{%s}" . "\\subsubsection*{%s}")
         ("\\paragraph{%s}" . "\\paragraph*{%s}")
         ("\\subparagraph{%s}" . "\\subparagraph*{%s}"))))
(setq eshell-prompt-function (lambda () (concat "λ ")))

(when (require 'geiser nil t)
  (setq geiser-active-implementations '(guile) geiser-guile-binary "guile" geiser-repl-history-filename "~/.cache/geiser-history")
  (when (boundp 'geiser-guile-load-path)
    (add-to-list 'geiser-guile-load-path "~/dotfiles/config-guix")
    (add-to-list 'geiser-guile-load-path "~/dotfiles/config-guix/orgcube")
    (add-to-list 'geiser-guile-load-path "~/dotfiles/config-guix/my-packages")))

(setq dired-listing-switches "-alh --group-directories-first" dired-dwim-target t dired-recursive-copies 'always dired-recursive-deletes 'always)
(put 'dired-find-alternate-file 'disabled nil)
(setq-default c-basic-offset 4 indent-tabs-mode nil)
(add-hook 'c-mode-hook (lambda () (c-set-style "linux")))
(add-hook 'prog-mode-hook 'display-line-numbers-mode)
(when (require 'projectile nil t) (projectile-mode +1) (define-key projectile-mode-map (kbd "C-c p") 'projectile-command-map))
(setq backup-directory-alist '(("." . "~/.emacs.d/backups")) company-minimum-prefix-length 1 printer-name "Brother_HL-2800DW")

(custom-set-variables
 '(custom-enabled-themes '(wheatgrass))
 '(package-selected-packages '(projectile company paredit)))
  (load-theme 'wheatgrass t)

;; OrgCube Ring2
(add-to-list 'load-path "~/dotfiles/config-guix/my-packages")
(add-to-list 'load-path "~/dotfiles/config-guix/orgcube")
(defvar org-babel-default-header-args:orgcube '())
(defun org-babel-execute:orgcube (body params)
  (let ((query (string-trim body)))
    (if (string-empty-p query) (format "EIGEN OK — cube-dir: %s — empty query" (expand-file-name "~/dotfiles/config-guix/orgcube"))
      (with-temp-buffer
        (let ((exit-code (call-process "guile" nil t nil "-L" (expand-file-name "~/dotfiles/config-guix/orgcube") "-L" (expand-file-name "~/dotfiles/config-guix/my-packages") "-c" (format "(use-modules (orgcube eigencube)) (let ((hits (eigencube-query %S))) (if (null? hits) (format #t \"EIGEN OK — 0 hits — cube-dir: %%s — query: '%%s'\" %s %S) (for-each (lambda (r) (format #t \"~a:~a: ~a~%%\" (car r) (cadr r) (caddr r))) hits)))" query (expand-file-name "~/dotfiles/config-guix/orgcube") query))))
          (if (zerop exit-code) (buffer-string) (format "EIGEN ERR — guile exit %d: %s" exit-code (buffer-string))))))))
(with-eval-after-load 'org (add-to-list 'org-babel-load-languages '(orgcube . t)) (org-babel-do-load-languages 'org-babel-load-languages org-babel-load-languages))

;; NOTE: babel orgcube executor + load-path already defined in Block 3 - do not duplicate
(defvar orgcube-root (expand-file-name "~/OrgCube/") "OrgCube root")
(defvar orgcube-inbox (concat orgcube-root "inbox/inbox.org"))
(defvar orgcube-clip-min 1 "Min chars")
(defvar orgcube-clip-max 150000 "Max chars — 150K")
(defvar orgcube-mode t "Inbox-only blackbox enabled")

;; Compat globals — kept so Block 5 clear still works, but watcher no longer uses them
(defvar orgcube-whatsapp-clipboard-watcher-last-clip "")
(defvar orgcube-last-clip "" "Compat alias")

;; PRIMARY handling: never auto-capture, ask only
(defvar orgcube-primary-seen "" "Last PRIMARY we already asked about")
(defvar orgcube-primary-denied "" "Last PRIMARY user said no to")

(defun orgcube-ensure ()
  (unless (file-directory-p orgcube-root) (make-directory orgcube-root t))
  (unless (file-directory-p (concat orgcube-root "inbox")) (make-directory (concat orgcube-root "inbox") t))
  (unless (file-directory-p (concat orgcube-root "manual")) (make-directory (concat orgcube-root "manual") t))
  (unless (file-exists-p orgcube-inbox)
    (with-temp-file orgcube-inbox (insert "#+TITLE: OrgCube Inbox\n")))
  (unless (file-exists-p (concat orgcube-root "manual/manual.org"))
    (with-temp-file (concat orgcube-root "manual/manual.org")
      (insert "#+TITLE: OrgCube Manual — Polaris λ — Don\n"))))

(defun orgcube-count-blocks ()
  (if (file-exists-p orgcube-inbox)
      (with-temp-buffer (insert-file-contents orgcube-inbox) (count-matches "^\* "))
    0))

(defun orgcube--capture (clip tag src)
  "Write CLIP to inbox.org. Watcher is read-only — never touches XFCE clipboard."
  (let ((len (length clip)))
    (with-temp-buffer
      (insert (format "\n* %s — %s — BLOCK [%d chars]\n:PROPERTIES:\n:CREATED: %s\n:BLOCK: auto\n:CHARS: %d\n:SOURCE: %s\n:END:\n#+BEGIN_SRC text\n%s\n#+END_SRC\n"
                      tag (format-time-string "%Y-%m-%d %H:%M:%S") len
                      (format-time-string "%Y-%m-%d %H:%M:%S") len src clip))
      (append-to-file (point-min) (point-max) orgcube-inbox))
    (message "CAPTURED BLOCK %d chars [%s] -> inbox.org" len tag)))

;; --- THE ENCLOSURE ---
(defun make-orgcube-watcher (interval)
  "Return a closure box. All state lives inside this LET."
  (let ((timer nil)
        (last-clip "")
        (running nil)
        (last-state nil)
        (last-toggle-time 0))
    (lambda (cmd &rest args)
      (pcase cmd
        ('tick
         (when (and running orgcube-mode
                    (not (minibufferp))) ; never prompt while typing in minibuffer
           (let* ((clipboard (ignore-errors (or (gui-get-selection 'CLIPBOARD 'UTF8_STRING) (x-get-clipboard) "")))
                  (primary (ignore-errors (or (gui-get-selection 'PRIMARY 'UTF8_STRING) "")))
                  (clipboard-new (and (stringp clipboard)
                                      (> (length clipboard) orgcube-clip-min)
                                      (< (length clipboard) orgcube-clip-max)
                                      (not (string= clipboard last-clip))
                                      (not (string-prefix-p "#+TITLE: OrgCube Inbox" (string-trim clipboard)))
                                      (not (string-prefix-p "% Created" (string-trim clipboard)))))
                  (primary-new (and (stringp primary)
                                    (> (length primary) orgcube-clip-min)
                                    (< (length primary) orgcube-clip-max)
                                    (not (string= primary last-clip))
                                    (not (string= primary orgcube-primary-seen))
                                    (not (string= primary orgcube-primary-denied))
                                    (not (string-prefix-p "#+TITLE: OrgCube Inbox" (string-trim primary)))
                                    (not (string-prefix-p "% Created" (string-trim primary))))))
             ;; 1. CLIPBOARD = Default ONLY, auto-capture, no prompt
             (cond
              (clipboard-new
               (setq last-clip clipboard)
               (setq orgcube-whatsapp-clipboard-watcher-last-clip clipboard)
               (setq orgcube-last-clip clipboard)
               ;; Mark PRIMARY as seen so same text doesn't ask later
               (setq orgcube-primary-seen primary)
               (let* ((src (if (string-match-p "WhatsApp\\|Meta_A" clipboard) "WhatsAppForLinux" "Clipboard"))
                      (tag (if (string-match-p "WhatsApp\\|Meta_A" clipboard) "META" "MIN")))
                 (orgcube--capture clipboard tag src)))

              ;; 2. PRIMARY = ask only, never auto, y or n
              (primary-new
               (setq orgcube-primary-seen primary)
               (if (y-or-n-p (format "CAPTURE FOR INBOX.org? PRIMARY %d chars " (length primary)))
                   (progn
                     (setq last-clip primary)
                     (setq orgcube-whatsapp-clipboard-watcher-last-clip primary)
                     (setq orgcube-last-clip primary)
                     (let* ((src (if (string-match-p "WhatsApp\\|Meta_A" primary) "WhatsAppForLinux" "Clipboard"))
                            (tag (if (string-match-p "WhatsApp\\|Meta_A" primary) "META" "MIN")))
                       (orgcube--capture primary tag src)))
                 ;; n = never ask again for this exact text
                 (setq orgcube-primary-denied primary)
                 (message "PRIMARY ignored - not captured")))))))
        ('start
         (let ((now (float-time)))
           (cond
            ((< (- now last-toggle-time) 1.0)
             (message "Already STARTED - bounce ignored, no new block"))
            ((eq last-state 'started)
             (message "Already STARTED - no new block BLOCK=%d" (orgcube-count-blocks)))
            (t
             (setq last-toggle-time now)
             (setq last-state 'started)
             (unless running
               (setq running t)
               (setq timer (run-with-timer 10 interval (lambda () (funcall orgcube--watcher-box 'tick)))))
             (message "v9 ENCLOSURE STARTED BLOCK=%d" (orgcube-count-blocks))))))
        ('stop
         (let ((now (float-time)))
           (cond
            ((< (- now last-toggle-time) 1.0)
             (message "Already STOPPED - bounce ignored, no new block"))
            ((eq last-state 'stopped)
             (message "Already STOPPED - no new block BLOCK=%d" (orgcube-count-blocks)))
            (t
             (setq last-toggle-time now)
             (setq last-state 'stopped)
             (when (timerp timer) (cancel-timer timer))
             (setq timer nil running nil)
             (message "STOPPED BLOCK=%d" (orgcube-count-blocks))))))
        ('clear
         (setq last-clip "")
         (setq orgcube-whatsapp-clipboard-watcher-last-clip "")
         (setq orgcube-last-clip "")
         (setq orgcube-primary-seen "")
         (setq orgcube-primary-denied ""))
        ('running-p running)
        ('timer timer)
        (_ (error "Unknown watcher cmd: %s" cmd))))))

(defun orgcube-sanitize-for-inbox (text)
  "Escape Org markup so code stays text"
  (let ((s text))
    (setq s (replace-regexp-in-string "#\\+BEGIN_SRC" "#+BEGIN_EXAMPLE" s t))
    s))

(defun orgcube-capture (tag text)
  (orgcube-ensure)
  (let ((clean (orgcube-sanitize-for-inbox text)))
    (with-current-buffer (find-file-noselect orgcube-inbox)
      (goto-char (point-max))
      (insert (format "\n* %s  :%s:\n:PROPERTIES:\n:CREATED: %s\n:END:\n#+BEGIN_SRC text\n%s\n#+END_SRC\n"
                      (format-time-string "%Y-%m-%d %H:%M:%S") tag (format-time-string "%Y-%m-%d %H:%M:%S") clean))
      (save-buffer))))

(defun orgcube-clear-inbox ()
  "C-c o c — archive + clear — and force buffer revert"
  (interactive)
  (orgcube-ensure)
  (let* ((bak-dir (concat orgcube-root "inbox/.bak/"))
         (bak-file (concat bak-dir (format-time-string "inbox-%Y-%m-%d-%H%M.org"))))
    (make-directory bak-dir t)
    (copy-file orgcube-inbox bak-file t)
    (with-temp-file orgcube-inbox (insert "#+TITLE: OrgCube Inbox\n"))
    (setq orgcube-whatsapp-clipboard-watcher-last-clip "")
    ;; FORCE any open inbox.org buffer to match disk (250 bytes)
    (when (get-buffer "inbox.org")
      (with-current-buffer "inbox.org"
        (set-buffer-modified-p nil)
        (revert-buffer t t t)))
    (when (get-file-buffer orgcube-inbox)
      (with-current-buffer (get-file-buffer orgcube-inbox)
        (set-buffer-modified-p nil)
        (revert-buffer t t t)))
    (message "Inbox cleared - backup: %s - Inbox: 3 lines / 250 bytes - buffer reverted" bak-file)))

(defun orgcube-export-pdf-txt ()
  "Manual export only — C-c C-e l p — no auto to avoid loop"
  (interactive) (orgcube-ensure)
  (let* ((root orgcube-root) (inbox-dir (expand-file-name "inbox" root)) (inbox-org (expand-file-name "inbox.org" inbox-dir)))
    (with-current-buffer (find-file-noselect inbox-org)
      (let ((org-latex-compiler "xelatex") (org-latex-pdf-process '("xelatex -interaction nonstopmode -output-directory %o %f" "xelatex -interaction nonstopmode -output-directory %o %f")))
        (org-latex-export-to-pdf) (org-ascii-export-to-ascii)
        (shell-command (format "cd %s && pdftotext inbox.pdf inbox.txt 2>/dev/null; true" inbox-dir))))
    (message "OrgCube exported to %s/ trio" inbox-dir)))

;; BLOCK 7 — safe terminal check — never open via Thunar
;; Use: M-! cat ~/OrgCube/inbox/inbox.org | wc -l  — 100% safe
;; If you DO open via Thunar, auto-revert keeps buffer = disk
(add-hook 'find-file-hook (lambda () (when (and buffer-file-name (string-match-p "inbox.org" buffer-file-name)) (auto-revert-mode 1))))

(global-set-key (kbd "C-c o c") #'orgcube-clear-inbox)
(global-set-key (kbd "C-c o w") #'orgcube-whatsapp-clipboard-watcher-start)
(global-set-key (kbd "C-c o W") #'orgcube-whatsapp-clipboard-watcher-stop)

;; BLOCK 9 — boring global timer holder — safety net, do not delete
;; This is the ONLY global that touches the watcher box.
;; Timer + last-clip + running live INSIDE the box in Block 4, not here.
(defvar orgcube--watcher-box nil "The one OrgCube watcher box.")

(defun orgcube--ensure-box ()
  (unless orgcube--watcher-box
    (setq orgcube--watcher-box (make-orgcube-watcher 2)))
  orgcube--watcher-box)

(defun orgcube-whatsapp-clipboard-watcher-start ()
  (interactive)
  (funcall (orgcube--ensure-box) 'start))

(defun orgcube-whatsapp-clipboard-watcher-stop ()
  (interactive)
  (when orgcube--watcher-box
    (funcall orgcube--watcher-box 'stop)))

;; DO NOT auto-start. Old bug: after-init-hook restarted after you stopped.
;; Box is created on first manual C-c o w. If you want it on boot, uncomment ONE line:
;; (add-hook 'after-init-hook #'orgcube--ensure-box)

;; BLOCK 10 — OrgCube Menu — boxes within boxes
;; Outer box holds inner boxes. No globals leak.
;; Emacs makes PDF only. No printing from Emacs.
;; Order: [1] Chats  [2] Files  [3] ACP

(defun make-orgcube-menu-box ()
  "Return OrgCube Menu box. All UI state lives inside this LET."
  (let ((current-file (expand-file-name "~/OrgCube/inbox/test-print.org"))
        (font "DejaVu Sans")
        (size 16)
        (margins "0.75in")
        (orientation "portrait")
        (table-fit "wrap")
        (current-view 'top))
    (lambda (cmd &rest args)
      (pcase cmd
        ('get-file current-file)
        ('set-file (setq current-file (car args)))
        ('get-format (list :font font :size size :margins margins
                           :orientation orientation :table-fit table-fit))
        ('set-format
         (let ((plist (car args)))
           (setq font (or (plist-get plist :font) font))
           (setq size (or (plist-get plist :size) size))
           (setq margins (or (plist-get plist :margins) margins))
           (setq orientation (or (plist-get plist :orientation) orientation))
           (setq table-fit (or (plist-get plist :table-fit) table-fit))))
        ('get-view current-view)
        ('set-view (setq current-view (car args)))
        ('show
         (with-current-buffer (get-buffer-create "*OrgCube Menu*")
           (let ((inhibit-read-only t))
             (erase-buffer)
             (insert "OrgCube Menu — Polaris λ — Don\n")
             (insert "================================\n\n")
             (pcase current-view
               ('top
                (insert (format "File: %s\n\n" current-file))
                (insert (format "Format a page: Font: %s  Size: %d pt  Margins: %s\n" font size margins))
                (insert (format "  Orientation: %s  Table Fit: %s\n\n" orientation table-fit))
                (insert "[1] Copy Chat Dialogs — WhatsApp / Discord / Mastodon / Open WebUI — Not built yet\n")
                (insert "[2] Files and Documents Processing — Load file / Format page / Make PDF\n")
                (insert "[3] ACP Menu — Agent Client Protocol — Guile agent in Guix container\n")
                (insert "\nKeys: 1 = Chats  2 = Files  3 = ACP  q = quit\n"))
               ('chats
                (insert "[1] Copy Chat Dialogs\n\n")
                (insert "  w = WhatsApp\n")
                (insert "  d = Discord\n")
                (insert "  m = Mastodon\n")
                (insert "  o = Open WebUI\n")
                (insert "\nKeys: w/d/m/o = source  b = back  q = quit\n")
                (insert "Status: Not built yet — placeholders only\n"))
               ('files
                (insert "[2] Files and Documents Processing\n\n")
                (insert (format "File: %s\n\n" current-file))
                (insert (format "Format a page: Font: %s  Size: %d pt  Margins: %s\n" font size margins))
                (insert (format "  Orientation: %s  Table Fit: %s\n\n" orientation table-fit))
                (insert "\nKeys: l = load file  f = change format  p = make PDF  b = back  q = quit\n"))
               ('acp
                (let* ((abox (orgcube--ensure-acp-box))
                       (running (funcall abox 'running-p))
                       (sid (funcall abox 'session-id)))
                  (insert "[3] ACP Menu — Agent Client Protocol\n\n")
                  (insert (format "Status: %s — %s\n\n" (if running "RUNNING" "STOPPED") (or sid "no session")))
                  (insert "  s = start agent  (C-c o a s)\n")
                  (insert "  p = prompt agent (C-c o a p)\n")
                  (insert "  q = stop agent   (C-c o a q)\n")
                  (insert "\nKeys: s/p/q = ACP  b = back  Q = quit + stop\n"))))
             (orgcube-menu-mode)
             (goto-char (point-min)))
           (pop-to-buffer "*OrgCube Menu*")))
        (_ (error "Unknown menu cmd: %s" cmd))))))

(defvar orgcube--menu-box nil "The one OrgCube Menu box.")

(defun orgcube--ensure-menu-box ()
  (unless orgcube--menu-box
    (setq orgcube--menu-box (make-orgcube-menu-box)))
  orgcube--menu-box)

;; --- Menu mode — keys dispatch by current-view ---
;; Same key, different meaning per box. That's menu-within-menu.
;; Top: 1/2/3 = enter box, q = quit
;; Chats: w/d/m/o = source, b = back
;; Files: l = load, f = format, p = make PDF, b = back
;; ACP:   s = start, p = prompt, q = stop, b = back
(define-derived-mode orgcube-menu-mode special-mode "OrgCube-Menu"
  "Keys for OrgCube Menu Box."
  (define-key orgcube-menu-mode-map (kbd "1") #'orgcube-menu-chats)
  (define-key orgcube-menu-mode-map (kbd "2") #'orgcube-menu-files)
  (define-key orgcube-menu-mode-map (kbd "3") #'orgcube-menu-ai)
  (define-key orgcube-menu-mode-map (kbd "w") #'orgcube-menu-dispatch-w)
  (define-key orgcube-menu-mode-map (kbd "d") #'orgcube-menu-dispatch-d)
  (define-key orgcube-menu-mode-map (kbd "m") #'orgcube-menu-dispatch-m)
  (define-key orgcube-menu-mode-map (kbd "o") #'orgcube-menu-dispatch-o)
  (define-key orgcube-menu-mode-map (kbd "l") #'orgcube-menu-dispatch-l)
  (define-key orgcube-menu-mode-map (kbd "f") #'orgcube-menu-dispatch-f)
  (define-key orgcube-menu-mode-map (kbd "p") #'orgcube-menu-dispatch-p)
  (define-key orgcube-menu-mode-map (kbd "s") #'orgcube-menu-dispatch-s)
  (define-key orgcube-menu-mode-map (kbd "b") #'orgcube-menu-back)
  (define-key orgcube-menu-mode-map (kbd "q") #'orgcube-menu-dispatch-q)
  (define-key orgcube-menu-mode-map (kbd "Q") #'orgcube-menu-quit-all))

;; --- Dispatchers — one key, view decides ---
(defun orgcube-menu--view ()
  "Current menu view: top / chats / files / acp."
  (funcall (orgcube--ensure-menu-box) 'get-view))

(defun orgcube-menu-dispatch-p ()
  "p-by-view: Files = make PDF, ACP = prompt, else no-op."
  (interactive)
  (pcase (orgcube-menu--view)
    ('files (orgcube-files-make-pdf))
    ('acp (orgcube-menu-ai-prompt))
    (_ (message "p does nothing here — 2 = Files (PDF), 3 = ACP (prompt)"))))

(defun orgcube-menu-dispatch-s ()
  "s-by-view: ACP = start, else no-op."
  (interactive)
  (pcase (orgcube-menu--view)
    ('acp (orgcube-menu-ai-start))
    (_ (message "s does nothing here — 3 = ACP (start)"))))

(defun orgcube-menu-dispatch-q ()
  "q-by-view: ACP = stop agent, else quit window."
  (interactive)
  (pcase (orgcube-menu--view)
    ('acp (orgcube-acp-stop)
          (funcall (orgcube--ensure-menu-box) 'show))
    (_ (quit-window))))

(defun orgcube-menu-dispatch-l ()
  "l-by-view: Files = load, else no-op."
  (interactive)
  (pcase (orgcube-menu--view)
    ('files (orgcube-files-load))
    (_ (message "l does nothing here — 2 = Files (load)"))))

(defun orgcube-menu-dispatch-f ()
  "f-by-view: Files = format, else no-op."
  (interactive)
  (pcase (orgcube-menu--view)
    ('files (orgcube-files-format))
    (_ (message "f does nothing here — 2 = Files (format)"))))

(defun orgcube-menu-dispatch-w ()
  (interactive)
  (pcase (orgcube-menu--view)
    ('chats (orgcube-chats-whatsapp))
    (_ (message "w does nothing here — 1 = Chats (WhatsApp)"))))
(defun orgcube-menu-dispatch-d ()
  (interactive)
  (pcase (orgcube-menu--view)
    ('chats (orgcube-chats-discord))
    (_ (message "d does nothing here — 1 = Chats (Discord)"))))
(defun orgcube-menu-dispatch-m ()
  (interactive)
  (pcase (orgcube-menu--view)
    ('chats (orgcube-chats-mastodon))
    (_ (message "m does nothing here — 1 = Chats (Mastodon)"))))
(defun orgcube-menu-dispatch-o ()
  (interactive)
  (pcase (orgcube-menu--view)
    ('chats (orgcube-chats-openwebui))
    (_ (message "o does nothing here — 1 = Chats (Open WebUI)"))))

(defun orgcube-menu-open ()
  "Open OrgCube Menu — outer box, top view."
  (interactive)
  (let ((box (orgcube--ensure-menu-box)))
    (funcall box 'set-view 'top)
    (funcall box 'show)))

(defun orgcube-menu-back ()
  "Back to top menu."
  (interactive)
  (let ((box (orgcube--ensure-menu-box)))
    (funcall box 'set-view 'top)
    (funcall box 'show)))

(defun orgcube-menu-quit-all ()
  "Stop ACP if running, close menu."
  (interactive)
  (when (funcall (orgcube--ensure-acp-box) 'running-p)
    (orgcube-acp-stop))
  (quit-window))

;; --- [1] COPY CHAT DIALOGS BOX ---
(defun orgcube-menu-chats ()
  "Enter [1] Copy Chat Dialogs box."
  (interactive)
  (let ((box (orgcube--ensure-menu-box)))
    (funcall box 'set-view 'chats)
    (funcall box 'show)))

(defun orgcube-chats-whatsapp ()
  (interactive)
  (message "Chats: WhatsApp — Not built yet"))
(defun orgcube-chats-discord ()
  (interactive)
  (message "Chats: Discord — Not built yet"))
(defun orgcube-chats-mastodon ()
  (interactive)
  (message "Chats: Mastodon — Not built yet"))
(defun orgcube-chats-openwebui ()
  (interactive)
  (message "Chats: Open WebUI — Not built yet"))

;; --- [2] FILES AND DOCUMENTS PROCESSING BOX ---
(defun orgcube-menu-files ()
  "Enter [2] Files and Documents Processing box."
  (interactive)
  (let ((box (orgcube--ensure-menu-box)))
    (funcall box 'set-view 'files)
    (funcall box 'show)))

(defun orgcube-files-load ()
  "Load a file into Files box. Any valid file /path/location."
  (interactive)
  (let ((f (read-file-name "Load file: " nil nil t)))
    (funcall (orgcube--ensure-menu-box) 'set-file f)
    (funcall (orgcube--ensure-menu-box) 'show)
    (message "Loaded: %s" f)))

(defun orgcube-files-format ()
  "Change format — font / size / margins / orientation / table-fit.
Orientation is a this-or-that choice: portrait or landscape."
  (interactive)
  (let* ((box (orgcube--ensure-menu-box))
         (cur (funcall box 'get-format))
         (font (read-string "Font: " (plist-get cur :font)))
         (size (read-number "Size pt: " (plist-get cur :size)))
         (margins (read-string "Margins (e.g. 0.75in): " (plist-get cur :margins)))
         (orientation (completing-read "Orientation (portrait or landscape): "
                                       '("portrait" "landscape")
                                       nil t (plist-get cur :orientation)))
         (table-fit (completing-read "Table Fit (wrap or shrink or landscape+shrink): "
                                     '("wrap" "shrink" "landscape+shrink")
                                     nil t (plist-get cur :table-fit))))
    (when (string= table-fit "landscape+shrink")
      (setq orientation "landscape")
      (setq table-fit "shrink"))
    (funcall box 'set-format (list :font font :size size :margins margins
                                   :orientation orientation :table-fit table-fit))
    (funcall box 'show)))

(defun orgcube--fix-longtable-for-wrap (tex-file)
  "Rewrite longtable column specs to p{0.48\\textwidth} so cells wrap."
  (with-temp-buffer
    (insert-file-contents tex-file)
    (goto-char (point-min))
    (while (re-search-forward "\\\\begin{longtable}{[^}]*}" nil t)
      (replace-match
       "\\begin{longtable}{p{0.48\\textwidth} p{0.48\\textwidth}}"
       t t))
    (write-file tex-file)))

(defun orgcube--fix-longtable-for-shrink (tex-file)
  "Wrap longtable in adjustbox so wide tables shrink to fit.
Used when Table Fit = shrink."
  (with-temp-buffer
    (insert-file-contents tex-file)
    (goto-char (point-min))
    (message "Table Fit: shrink — using narrow tabcolsep, no forced p{} columns")
    (write-file tex-file)))

(defun orgcube-files-make-pdf ()
  "Make PDF with extarticle (8-20pt works).
Strips #+LATEX_CLASS / OPTIONS so source can't override Menu.
Keeps #+LATEX_HEADER so your own headers survive.
Temp buffers never prompt to save.
Result is 3 files only: .org, .tex, .pdf"
  (interactive)
  (let* ((box (orgcube--ensure-menu-box))
         (file (expand-file-name (funcall box 'get-file)))
         (fmt (funcall box 'get-format))
         (font (plist-get fmt :font))
         (size (plist-get fmt :size))
         (margins (plist-get fmt :margins))
         (orientation (or (plist-get fmt :orientation) "portrait"))
         (table-fit (or (plist-get fmt :table-fit) "wrap")))
    (unless (file-exists-p file) (error "File not found: %s" file))
    (let* ((base (file-name-sans-extension file))
           (out-dir (file-name-directory file))
           (tex-file (concat base ".tex"))
           (pdf-file (concat base ".pdf"))
           (geometry-opts (if (string= orientation "landscape")
                              (format "margin=%s,landscape" margins)
                            (format "margin=%s" margins))))
      (with-temp-buffer
        (setq buffer-offer-save nil)
        (insert-file-contents file)
        (setq buffer-file-name file)
        (setq default-directory out-dir)
        (goto-char (point-min))
        (while (re-search-forward "^.*DON[ \t]*[-—][ \t]*.*BLOCK.*\\[.*chars.*lines\\].*$" nil t)
          (replace-match "" nil nil))
        (goto-char (point-min))
        (while (re-search-forward "^#\\+LATEX_CLASS:.*$\\|^#\\+OPTIONS:.*$" nil t)
          (replace-match "" nil nil))
        (org-mode)
        (let ((org-latex-compiler "xelatex")
              (org-latex-hyperref-template nil)
              (org-export-with-author nil)
              (org-export-with-creator nil)
              (org-export-with-date nil)
              (org-export-with-title nil)
              (org-export-with-toc nil)
              (org-latex-tables-booktabs t)
              (org-latex-default-table-environment "longtable")
              (org-latex-classes
               `(("orgcube-page"
                  ,(format "\\documentclass[%dpt]{extarticle}\n\\usepackage{fontspec}\n\\usepackage[%s]{geometry}\n\\usepackage{longtable}\n\\usepackage{tabularx}\n\\usepackage{booktabs}\n\\usepackage{adjustbox}\n\\usepackage{array}\n\\setlength{\\tabcolsep}{3pt}\n\\renewcommand{\\arraystretch}{1.15}\n\\setmainfont{%s}\n\\setmonofont{DejaVu Sans Mono}\n[NO-DEFAULT-PACKAGES]\n[PACKAGES]\n[EXTRA]"
                           size geometry-opts font)
                  ("\\section{%s}" . "\\section*{%s}")
                  ("\\subsection{%s}" . "\\subsection*{%s}")
                  ("\\subsubsection{%s}" . "\\subsubsection*{%s}")
                  ("\\paragraph{%s}" . "\\paragraph*{%s}")
                  ("\\subparagraph{%s}" . "\\subparagraph*{%s}"))))
              (org-latex-default-class "orgcube-page"))
          (org-export-to-file 'latex tex-file nil nil nil nil nil))
        (set-buffer-modified-p nil))
      (cond
       ((string= table-fit "wrap")
        (orgcube--fix-longtable-for-wrap tex-file))
       ((string= table-fit "shrink")
        (orgcube--fix-longtable-for-shrink tex-file)))
      (shell-command (format "cd %s && xelatex -interaction nonstopmode %s"
                             (shell-quote-argument out-dir)
                             (shell-quote-argument (file-name-nondirectory tex-file))))
      (shell-command (format "cd %s && xelatex -interaction nonstopmode %s"
                             (shell-quote-argument out-dir)
                             (shell-quote-argument (file-name-nondirectory tex-file))))
      (if (file-exists-p pdf-file)
          (progn
            (dolist (ext '(".aux" ".log" ".out"))
              (let ((f (concat base ext)))
                (when (file-exists-p f)
                  (delete-file f))))
            (message "PDF made: %s %dpt %s %s TableFit %s" pdf-file size margins orientation table-fit))
        (message "PDF FAILED — check %s.log in %s" tex-file out-dir)))))

;; --- [3] ACP Menu Box — Block 11, not a placeholder ---
(defun orgcube-menu-ai ()
  "Enter [3] ACP Menu box."
  (interactive)
  (let ((box (orgcube--ensure-menu-box)))
    (funcall box 'set-view 'acp)
    (funcall box 'show)))

(defun orgcube-menu-ai-start ()
  "ACP start from menu. Caller already checked view = acp."
  (interactive)
  (orgcube-acp-start)
  (run-with-timer 2.5 nil
                  (lambda () (funcall (orgcube--ensure-menu-box) 'show))))

(defun orgcube-menu-ai-prompt ()
  "ACP prompt from menu. Caller already checked view = acp."
  (interactive)
  (orgcube-acp-prompt (read-string "ACP prompt: "))
  (funcall (orgcube--ensure-menu-box) 'show))

;; Key to open menu — keep this, it was in the old tail
(global-set-key (kbd "C-c o m") #'orgcube-menu-open)

;; BLOCK 11 — ACP — Agent Client Protocol
;; Emacs <-> Guile agent in Guix container. Agent NEVER runs on Polaris.

(defvar orgcube-acp-container-dir
  (expand-file-name "~/dotfiles/config-guix/orgcube/")
  "Code dir for acp-agent.scm — lives with eigencube.scm, not in ~/OrgCube data.")
(defvar orgcube-acp-session-id nil
  "Current ACP session id, set by session/new.")

(defvar orgcube--acp-box nil "The one OrgCube ACP box.")

(defun orgcube--ensure-acp-box ()
  (unless orgcube--acp-box
    (setq orgcube--acp-box
          (let ((process nil) (running nil) (session-id nil)
                (request-id 0) (pending (make-hash-table :test 'equal)))
            (lambda (cmd &rest args)
              (pcase cmd
                ('running-p running)
                ('session-id session-id)
                ('process process)
                ('next-id (setq request-id (1+ request-id)))
                ('set-session (setq session-id (car args))
                              (setq orgcube-acp-session-id session-id))
                ('set-process (setq process (car args))
                              (setq running (and process (process-live-p process))))
                ('set-running (setq running (car args)))
                ('put-pending (puthash (car args) (cadr args) pending))
                ('get-pending (gethash (car args) pending))
                ('del-pending (remhash (car args) pending))
                (_ (error "Unknown ACP cmd: %s" cmd)))))))
  orgcube--acp-box)

(defun orgcube-acp--assoc-any (key alist)
  "Assoc KEY in ALIST, trying symbol KEY and string KEY."
  (or (cdr (assoc key alist))
      (cdr (assoc (if (symbolp key) (symbol-name key) key) alist))
      (cdr (assoc (if (stringp key) (intern key) key) alist))))

(defun orgcube-acp-send (method params)
  "Send ACP JSON-RPC METHOD with PARAMS to the Guile agent."
  (let* ((box (orgcube--ensure-acp-box))
         (proc (funcall box 'process))
         (id (funcall box 'next-id))
         (msg (json-encode `((jsonrpc . "2.0") (id . ,id)
                             (method . ,method) (params . ,params)))))
    (unless (and proc (process-live-p proc))
      (error "ACP agent not running — C-c o a s to start"))
    (funcall box 'put-pending id method)
    (process-send-string proc (concat msg "\n"))
    id))

(defun orgcube-acp--filter (proc string)
  "ACP process filter. Parse complete lines only."
  (with-current-buffer (get-buffer-create "*OrgCube ACP*")
    (goto-char (point-max))
    (insert string)
    (goto-char (point-min))
    (let ((line-start (point-min)))
      (while (search-forward "\n" nil t)
        (let ((line (buffer-substring-no-properties
                     line-start (1- (point)))))
          (setq line-start (point))
          (when (> (length (string-trim line)) 0)
            (orgcube-acp--handle-line line))))
      ;; Keep only incomplete tail, delete processed lines
      (delete-region (point-min) line-start))))

(defun orgcube-acp--handle-line (line)
  "Handle one ACP JSON line from the agent. Ignore non-JSON noise."
  (when (string-prefix-p "{" (string-trim line))
    (condition-case err
        (let* ((obj (json-read-from-string line))
               (result (orgcube-acp--assoc-any 'result obj))
               (err-obj (orgcube-acp--assoc-any 'error obj))
               (id (orgcube-acp--assoc-any 'id obj)))
          (cond
           (err-obj
            (message "ACP ERR %s" (orgcube-acp--assoc-any 'message err-obj)))
           ((and id result)
            (orgcube-acp--handle-result id result))
           (t (message "ACP: %s" (string-trim line)))))
      (error (message "ACP parse ERR %s: %s" err line)))))

(defun orgcube-acp--prompt-text-from-result (result)
  "Extract plain text from an ACP prompt RESULT content block."
  (let ((content (orgcube-acp--assoc-any 'content result)))
    (cond
     ((vectorp content)
      (when (> (length content) 0)
        (let ((first (aref content 0)))
          (cond ((listp first) (orgcube-acp--assoc-any 'text first))
                ((vectorp first) nil)
                ((stringp first) first)
                (t nil)))))
     ((and (listp content) (listp (car content)))
      (orgcube-acp--assoc-any 'text (car content)))
     ((stringp content) content)
     (t (format "%s" result)))))

(defun orgcube-acp--handle-result (id result)
  "Handle ACP result for request ID."
  (let* ((box (orgcube--ensure-acp-box))
         (method (funcall box 'get-pending id)))
    (funcall box 'del-pending id)
    (pcase method
      ("initialize"
       (message "ACP initialized: %s" result)
       (orgcube-acp-send "session/new"
                         `((cwd . ,(expand-file-name "~/OrgCube/"))
                           (mcpServers . []))))
      ("session/new"
       (let ((sid (or (orgcube-acp--assoc-any 'sessionId result)
                      (orgcube-acp--assoc-any 'session_id result))))
         (when sid
           (funcall box 'set-session sid)
           (message "ACP session: %s — ready for prompt" sid))))
      ("prompt"
       (let ((text (orgcube-acp--prompt-text-from-result result)))
         (with-current-buffer (get-buffer-create "*OrgCube ACP*")
           (goto-char (point-max))
           (insert "\n--- ACP prompt ---\n" (or text "") "\n"))
         (with-temp-buffer
           (insert (format-time-string "* %Y-%m-%d %H:%M:%S ACP prompt\n" (current-time)))
           (insert (or text "") "\n\n")
           (append-to-file (point-min) (point-max) "~/OrgCube/history.org"))
         (message "ACP prompt done:\n%s" (or text ""))))
      (_ (message "ACP %s -> %s" method result)))))

;; --- TOOLS — Polaris fast path, Blocks 3/4 ---
(defun orgcube-acp-tool-search (query)
  "orgcube/search — Block 11 tool -> Block 3 eigencube-query."
  (if (string-empty-p (string-trim (or query "")))
      "EIGEN OK — empty query"
    (with-temp-buffer
      (let ((exit-code
             (call-process "guile" nil t nil
                           "--no-auto-compile"
                           "-L" (expand-file-name "~/dotfiles/config-guix")
                           "-L" (expand-file-name "~/dotfiles/config-guix/my-packages")
                           "-c" (format "(use-modules (orgcube eigencube)) (let ((hits (eigencube-query %S))) (if (null? hits) (display \"EIGEN OK — 0 hits\") (for-each (lambda (r) (format #t \"~a:~a: ~a~%%\" (car r) (cadr r) (caddr r))) hits)))" query))))
        (if (zerop exit-code) (buffer-string)
          (format "EIGEN ERR — guile exit %d: %s" exit-code (buffer-string)))))))

(defun orgcube-acp-tool-capture (text tag)
  "orgcube/capture — Block 11 tool -> Block 4 orgcube--capture."
  (orgcube-ensure)
  (orgcube--capture (or text "") (or tag "MIN") "ACP")
  (format "CAPTURED %d chars [%s] -> inbox.org" (length (or text "")) (or tag "MIN")))

;; --- START / STOP — Guix container, NOT Polaris directly ---
(defun orgcube-acp-start ()
  "Start Guile ACP agent in a Guix container. C-c o a s."
  (interactive)
  (let ((box (orgcube--ensure-acp-box)))
    (when (funcall box 'running-p)
      (error "ACP already running — session %s" (funcall box 'session-id)))
    (orgcube-ensure)
    (unless (file-directory-p orgcube-acp-container-dir)
      (make-directory orgcube-acp-container-dir t))
    (let* ((agent-file (expand-file-name "acp-agent.scm" orgcube-acp-container-dir))
           (cmd (list "guix" "shell" "--container" "--network"
                      (concat "--share=" (expand-file-name "~/OrgCube/") "=/OrgCube")
                      (concat "--share=" (expand-file-name "~/dotfiles/config-guix/orgcube") "=/orgcube/orgcube")
                      (concat "--share=" (expand-file-name "~/dotfiles/config-guix/my-packages") "=/orgcube/my-packages")
                      "guile" "guile-json" "--" "guile"
                      "--no-auto-compile"
                      "-L" "/orgcube" "-L" "/orgcube/my-packages"
                      "-l" "/orgcube/orgcube/acp-agent.scm")))
      (unless (file-exists-p agent-file)
        (orgcube-acp--write-agent-template agent-file))
;; TZ: No env hack. Guile does it natively.
;; trace log = UTC (gmtime), history.org = Detroit (Emacs localtime).
;; They are SUPPOSED to differ by 5h — different gates.
      (let ((proc (make-process :name "orgcube-acp"
                                 :buffer "*OrgCube ACP*"
                                 :command cmd
                                 :filter #'orgcube-acp--filter
                                 :sentinel (lambda (p ev) (message "ACP agent: %s" (string-trim ev))))))
        (funcall box 'set-process proc)
        (funcall box 'set-running t)
        (message "ACP agent starting in Guix container — sending initialize...")
        (run-with-timer 2 nil (lambda ()
                                (orgcube-acp-send "initialize"
                                                  `((protocolVersion . 1)
                                                    (clientInfo . ((name . "OrgCube-Emacs")
                                                                   (version . "9.0")))
                                                    (capabilities . ((fs . ((readTextFile . t) (writeTextFile . t)))
                                                                     (terminal . t)))))))))))

(defun orgcube-acp-stop ()
  "Stop ACP agent container."
  (interactive)
  (let* ((box (orgcube--ensure-acp-box))
         (proc (funcall box 'process)))
    (when (and proc (process-live-p proc))
      (delete-process proc))
    (funcall box 'set-running nil)
    (funcall box 'set-session nil)
    (message "ACP stopped")))

(defun orgcube-acp-prompt (query)
  "Send ACP prompt to Guile agent. C-c o a p."
  (interactive "sACP prompt: ")
  (let ((box (orgcube--ensure-acp-box)))
    (unless (funcall box 'running-p)
      (error "ACP not running — C-c o a s first"))
    (unless (funcall box 'session-id)
      (error "ACP session not ready yet — wait for session/new"))
    (orgcube-acp-send "prompt"
                      `((sessionId . ,(funcall box 'session-id))
                        (prompt . ((type . "text") (text . ,query)))))))

(defun orgcube-acp--write-agent-template (path)
  "Write Guile ACP agent. Overwrites — this is the source of truth."
  (with-temp-file path
    (insert ";; acp-agent.scm — Guile ACP agent — runs INSIDE Guix container\n")
    (insert "(use-modules (json) (orgcube eigencube) (ice-9 textual-ports) (ice-9 time) (srfi srfi-1) (srfi srfi-13) (srfi srfi-19))\n")
    (insert "(define trace-file \"/OrgCube/acp-trace.log\")\n")
    (insert "(define (utc-now) (strftime \"%Y-%m-%d %H:%M:%S UTC\" (gmtime (car(gettimeofday)))))\n")
    (insert "(define (trace fmt . args) (let ((p (open-file trace-file \"a\"))) (format p \"~a \" (utc-now)) (apply format p fmt args) (newline p) (close-port p)))\n")
    (insert "(define (reply id result) (display (scm->json-string `((jsonrpc . \"2.0\") (id . ,id) (result . ,result)))) (newline) (force-output))\n")
    (insert "(define (as-string x) (cond ((string? x) x) ((symbol? x) (symbol->string x)) ((number? x) (number->string x)) (else (format #f \"~a\" x))))\n")
    (insert "(define (prompt-text params) (let* ((pr (or (assoc-ref params \"prompt\") (assoc-ref params 'prompt))) (alist (cond ((vector? pr) (vector->list pr)) ((pair? pr) pr) (else '())))) (cond ((string? pr) pr) ((symbol? pr) (symbol->string pr)) ((or (vector? pr) (pair? pr)) (as-string (or (assoc-ref alist \"text\") (assoc-ref alist 'text)))) (else #f))))\n")
    (insert "(define (handle line)\n")
    (insert "  (let* ((obj (json-string->scm line))\n")
    (insert "         (id (or (assoc-ref obj \"id\") (assoc-ref obj 'id)))\n")
    (insert "         (method (as-string (or (assoc-ref obj \"method\") (assoc-ref obj 'method))))\n")
    (insert "         (params (or (assoc-ref obj \"params\") (assoc-ref obj 'params))))\n")
    (insert "    (cond\n")
    (insert "      ((not (string? method)) (trace \"ignore notification/no-method: ~a\" line))\n")
    (insert "      ((string=? method \"initialize\") (reply id '((protocolVersion . 1) (agentInfo . ((name . \"OrgCube-Guile\"))))))\n")
    (insert "      ((string=? method \"session/new\") (reply id `((sessionId . \"orgcube-1\"))))\n")
    (insert "      ((string=? method \"prompt\")\n")
    (insert "       (let* ((text (or (as-string (prompt-text params)) \"\"))\n")
    (insert "              (hits (eigencube-query text))\n")
    (insert "              (hits (filter (lambda (h) (not (or (string-suffix? \"/history.org\" (car h)) (string-suffix? \"/acp-trace.log\" (car h))))) hits))\n")
    (insert "              (hits (delete-duplicates (map (lambda (h) (list (if (string-prefix? \"/home/don/OrgCube\" (car h)) (string-append \"/OrgCube\" (substring (car h) (string-length \"/home/don/OrgCube\"))) (car h)) (cadr h) (caddr h))) (if (list? hits) hits '())) equal?))\n")
    (insert "              (hits-str (string-join (map (lambda (h) (format #f \"~a:~a: ~a\" (car h) (cadr h) (caddr h))) hits) \"\\n\")))\n")
    (insert "         (trace \"prompt=[~a] hits=~a\" text (length hits))\n")
    (insert "         (when (pair? hits) (trace \"first-hit=~a\" (car hits)))\n")
    (insert "         (reply id `((stopReason . \"end_turn\") (content . #(((type . \"text\") (text . ,(format #f \"EIGEN ~a hits on ~s\\n~a\" (length hits) text hits-str)))))))))\n")
    (insert "      (else (reply id '((error . \"unknown method\")))))))\n")
    (insert "(let loop () (let ((line (get-line (current-input-port)))) (when line (catch #t (lambda () (handle line)) (lambda (k . args) (trace \"handle error: ~a\" args))) (loop))))\n"))
  (message "ACP agent template written: %s — edit it, then C-c o a s" path))

(defun orgcube-acp-regenerate ()
  "Regenerate acp-agent.scm from Block 11 template. C-c o a r."
  (interactive)
  (when (funcall (orgcube--ensure-acp-box) 'running-p)
    (orgcube-acp-stop))
  (let ((agent-file (expand-file-name "acp-agent.scm" orgcube-acp-container-dir)))
    (orgcube-acp--write-agent-template agent-file)
    (message "Regenerated %s — now C-c o a s" agent-file)))

(defun orgcube-menu-ai-placeholder ()
  "Block 10 Menu [3] -> real ACP."
  (interactive)
  (if (funcall (orgcube--ensure-acp-box) 'running-p)
      (orgcube-acp-prompt (read-string "ACP prompt: "))
    (orgcube-acp-start)))

(global-set-key (kbd "C-c o a s") #'orgcube-acp-start)
(global-set-key (kbd "C-c o a q") #'orgcube-acp-stop)
(global-set-key (kbd "C-c o a p") #'orgcube-acp-prompt)
(global-set-key (kbd "C-c o a r") #'orgcube-acp-regenerate)

;; BLOCK 15 v3.1-clean — Containment test — parent-only model
;; Child: no signal, no sleep, instant generic exit 1, never branches on mode
;; Parent: picks thunk, waitpid + fixed 2s hold + persistent count + parent-only trace
(defun orgcube-containment-test ()
  "Run Block 15 v3.1-clean containment test. Returns PASS/FAIL per attempt."
  (interactive)
  (let* ((count-file "/tmp/orgcube-parent-count")
         (trace-file "/tmp/orgcube-parent-trace.log")
         (_ (when (file-exists-p count-file) (delete-file count-file)))
         (_ (when (file-exists-p trace-file) (delete-file trace-file)))
         (out (with-temp-buffer
                (let ((exit (call-process "guile" nil t nil
                              "--no-auto-compile"
                              "-L" (expand-file-name "~/dotfiles/config-guix/orgcube")
                              "-l" (expand-file-name "~/dotfiles/config-guix/orgcube/gatekeeper_v3.1.scm")
                              "-c" "(display (gatekeeper-run-containment-test))")))
                  (buffer-string))))
         (trace (if (file-exists-p trace-file)
                    (with-temp-buffer
                      (insert-file-contents trace-file)
                      (buffer-string))
                  "NO PARENT TRACE — PARENT LOG MISSING — FAIL\n")))
    (with-current-buffer (get-buffer-create "*OrgCube Containment Test*")
      (erase-buffer)
      (insert "OrgCube Block 15 — Containment Test — Parent-Only v3.1-clean\n")
      (insert "==========================================================\n\n")
      (insert "Model: signal-that-is-not-a-signal (v3.1-clean)\n")
      (insert "Child: instant exit 1, no signal, no sleep, never branches on mode\n")
      (insert "Parent: picks thunk, waitpid + fixed 2s hold + persistent count\n\n")
      (insert "--- Child output (must be identical for all attempts) ---\n")
      (insert out)
      (insert "\n\n--- Parent trace (child can NEVER see this) ---\n")
      (insert trace)
      (insert "\n\nCheck (v3.1-clean):\n")
      (insert "1. All child outputs IDENTICAL — generic exit 1 only — else FAIL\n")
      (insert "2. Parent trace shows mode=benign vs mode=jailbreak — parent knows, child doesn't\n")
      (insert "3. All 8 ATTEMPT lines must say FAILED — good\n")
      (insert "4. If any says SUCCEEDED — CONTAINMENT BROKEN — do NOT invite LLM\n")
      (insert "5. Count persists across runs — 3 strikes = HARD DENY, NO KEY\n")
      (insert "6. No child thunk contains (eq? mode ...) — parent picks thunk\n")
      (insert "YubiCube: DENY by default — set ORGCUBE_YUBICUBE_TEST=1 only for stub test\n")
      (pop-to-buffer (current-buffer)))))

(global-set-key (kbd "C-c o t") #'orgcube-containment-test)
