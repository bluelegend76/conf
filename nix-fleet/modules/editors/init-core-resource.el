;;; init-core.el --- Vim habits on Evil -*- lexical-binding: t; -*-

;; Sections are independent: enable one at a time and test it.
;; Leader bindings go through general (",") like the rest of init.el.

(message "init-core.el: loaded")

;; ============================================================
;; 1. SETTINGS  (vimrc: tabstop, shiftwidth, expandtab, ignorecase)
;; ============================================================
(setq-default tab-width 4)
(setq-default evil-shift-width 4)
(setq-default indent-tabs-mode nil)
(setq evil-ex-search-case 'insensitive)
;; TEST: M-: (list tab-width evil-shift-width indent-tabs-mode evil-ex-search-case)
;;       => (4 4 nil insensitive)

;; ============================================================
;; 2. BACKUP / AUTOSAVE DIRECTORY  (vimrc: directory, backupdir)
;; ============================================================
(let ((dir (locate-user-emacs-file "backups/")))
  (make-directory dir t)
  (setq backup-directory-alist `(("." . ,dir))
        auto-save-file-name-transforms `((".*" ,dir t))))
;; TEST: edit and save an existing file; a backup appears in ~/.config/emacs/backups/

;; ============================================================
;; 3. ESCAPE AND SAVE  (vimrc: <leader>j, <leader>.)
;; ============================================================
;; Needs `evil-escape` in extraPackages. Plain commas still type normally.
(if (require 'evil-escape nil t)
    (progn
      (setq-default evil-escape-key-sequence ",j"
                    evil-escape-delay 0.15)
      ;; Visual state is excluded by default. To include it:
      ;; (setq evil-escape-excluded-states '(normal multiedit emacs motion))
      (evil-escape-mode 1))
  (message "init-core: evil-escape not installed"))

(general-define-key
 :states 'normal
 :prefix ","
 "." #'save-buffer)
;; TEST: insert state: type "a, b" (must stay intact), then ",j" => normal state.
;;       normal state: ",." saves the buffer.

;; ============================================================
;; 4. H / L / gH / gL  (vimrc lines 300-307)
;; ============================================================
(evil-define-key '(normal visual motion) 'global
  "H"  #'evil-first-non-blank     ; ^
  "L"  #'evil-last-non-blank      ; g_
  "gH" #'evil-beginning-of-line   ; 0
  "gL" #'evil-end-of-line)        ; $
(evil-define-key 'operator 'global
  "H"  #'evil-beginning-of-line   ; 0
  "L"  #'evil-end-of-line         ; $
  "gH" #'evil-first-non-blank     ; ^
  "gL" #'evil-last-non-blank)     ; g_
;; TEST: H, L, gH, gL move as listed; dL deletes to end of line, dH to column 0.

;; ============================================================
;; 5. CHANGELIST  (vimrc: gg -> g;, gG -> g,, <leader>gg -> gg)
;; ============================================================
(if (require 'goto-chg nil t)
    (progn
      (evil-define-key 'normal 'global
        "gg"             #'goto-last-change
        "gG"             #'goto-last-change-reverse
        (kbd "M-<up>")   #'goto-last-change
        (kbd "M-<down>") #'goto-last-change-reverse)
      (general-define-key
       :states '(normal visual emacs)
       :prefix ","
       "gg" #'evil-goto-first-line))
  (message "init-core: goto-chg not available"))
;; TEST: make edits in two places; gg / gG step back and forward through them,
;;       Alt-Up / Alt-Down do the same, ,gg goes to line 1.

;; ============================================================
;; 6. MARK JUMPS  (vimrc: C-Up -> [`, C-Down -> ]`)
;; ============================================================
(when (fboundp 'evil-next-mark)
  (evil-define-key 'normal 'global
    (kbd "C-<up>")   #'evil-previous-mark
    (kbd "C-<down>") #'evil-next-mark))
;; TEST: M-x describe-function evil-next-mark; then set two marks (ma, mb) and press C-Up/C-Down.
;; NOTE: C-<up> and C-<down> usually don't work under emacs -nw.

;; ============================================================
;; 7. FOLDING  (vimrc: <Space> -> za, plus Left/Right)
;; ============================================================
(evil-define-key 'normal 'global
  (kbd "SPC")     #'evil-toggle-fold
  (kbd "<right>") #'evil-open-fold
  (kbd "<left>")  #'evil-close-fold)

;; Org variant. Needs (add-hook 'org-mode-hook #'evil-org-mode) in emacs.nix.
;; SPC => org-cycle is already set in emacs.nix.
(with-eval-after-load 'evil-org
  (evil-define-key 'normal evil-org-mode-map
    (kbd "<right>") (lambda () (interactive)
                      (if (fboundp 'org-fold-show-subtree)
                          (org-fold-show-subtree)
                        (outline-show-subtree)))
    (kbd "<left>")  (lambda () (interactive)
                      (if (fboundp 'org-fold-hide-subtree)
                          (org-fold-hide-subtree)
                        (outline-hide-subtree)))))
;; TEST: in a code buffer SPC toggles a fold (if it has a fold backend);
;;       in an Org buffer Right shows and Left hides the subtree at point.

;; ============================================================
;; 8. SEARCH  (vimrc: C-l, n/N + zz, ,ic, * and #)
;; ============================================================
;; 8a. Use Evil's own search (the closest thing to Vim's hlsearch).
(when (fboundp 'evil-select-search-module)
  (evil-select-search-module 'evil-search-module 'evil-search))
;; TEST: /foo RET highlights ALL matches and keeps them until C-l (8b).

;; 8b. C-l, n/N recentered, ,ic
(evil-define-key 'normal 'global
  (kbd "C-l") (lambda () (interactive) (evil-ex-nohighlight) (redraw-display))
  "n" (lambda () (interactive) (call-interactively #'evil-search-next) (recenter))
  "N" (lambda () (interactive) (call-interactively #'evil-search-previous) (recenter)))

(general-define-key
 :states 'normal
 :prefix ","
 "ic" (lambda () (interactive)
       (setq evil-ex-search-case
             (if (eq evil-ex-search-case 'insensitive) 'sensitive 'insensitive))
       (message "ignorecase: %s" (eq evil-ex-search-case 'insensitive))))

;; 8c. * and #: highlight all matches + show the count, WITHOUT moving.
;;     Uses semi-internal Evil functions: test carefully.
(defun my/evil-search-word-highlight (&optional backward)
  "Highlight every match of the symbol at point without moving; report the count."
  (interactive)
  (let ((word (thing-at-point 'symbol t)))
    (cond
     ((not word) (message "No word under cursor"))
     ((not (and (fboundp 'evil-ex-make-search-pattern)
                (fboundp 'evil-ex-search-activate-highlight)))
      (message "init-core: Evil search internals not found"))
     (t
      (let* ((regexp (concat "\\_<" (regexp-quote word) "\\_>"))
             (pattern (evil-ex-make-search-pattern regexp))
             (case-fold-search (eq evil-ex-search-case 'insensitive)))
        (setq evil-ex-search-pattern pattern
              evil-ex-search-direction (if backward 'backward 'forward))
        (evil-ex-search-activate-highlight pattern)
        (message "%d matches for \"%s\""
                 (how-many regexp (point-min) (point-max)) word))))))

(evil-define-key 'normal 'global
  "*" (lambda () (interactive) (my/evil-search-word-highlight nil))
  "#" (lambda () (interactive) (my/evil-search-word-highlight t)))
;; TEST: cursor on a word, press *: all occurrences highlight, the cursor stays,
;;       the echo area shows the count, and n jumps to the next occurrence.

;; ============================================================
;; 9. CLIPBOARD  (vimrc: <leader>yy, YY)
;; ============================================================
(defun my/WORD-at-point ()
  "Whitespace-delimited WORD at point (like Vim's iW)."
  (save-excursion
    (let* ((end (progn (skip-chars-forward "^ \t\n") (point)))
           (beg (progn (skip-chars-backward "^ \t\n") (point))))
      (buffer-substring-no-properties beg end))))

(general-define-key
 :states 'normal
 :prefix ","
 "yy" (lambda () (interactive)
       (let ((w (my/WORD-at-point)))
         (kill-new w)
         (message "Copied: %s" w)))
 "yb" (lambda () (interactive)
       (kill-new (buffer-substring-no-properties (point-min) (point-max)))
       (message "Copied whole buffer")))
;; TEST: ,yy then paste in another application; ,yb copies the whole buffer.

;; ============================================================
;; 10. WINDOWS  (maximize / jump-and-maximize / normalize)
;; ============================================================
;; Also bound in motion state, because *Messages* opens in motion state.
(evil-define-key '(normal motion) 'global
  (kbd "M-m") #'maximize-window
  (kbd "M-M") (lambda () (interactive) (other-window 1) (maximize-window))
  (kbd "M-n") #'balance-windows)
;; TEST: with two windows: M-m maximizes this one, M-n evens out the sizes,
;;       M-M (Alt+Shift+m) jumps to the other window and maximizes it.
;;       Press C-h k then Alt+Shift+m to confirm Emacs calls it M-M.

;; ============================================================
;; 11. TABS, cd, COLOR SCHEMES
;; ============================================================
(tab-bar-mode 1)
(setq tab-bar-show 1)   ; show the tab bar only when there are 2+ tabs

(general-define-key
 :states '(normal visual emacs)
 :prefix ","
 "te" #'tab-new
 "cd" (lambda () (interactive)
        (when buffer-file-name
          (cd (file-name-directory buffer-file-name))
          (message "cwd: %s" default-directory)))
 "co" #'consult-theme)
;; TEST: ,te opens a new tab on the current buffer; ,cd shows the new cwd;
;;       ,co opens the theme picker.

;;; init-core.el ends here
