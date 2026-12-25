;;; vim-migration.el --- Day-to-day keyboard bindings/settings ported from vimrc-core.vim -*- lexical-binding: t; -*-
; __ ;

;; This file holds the "regular keyboard-centric bindings and settings"
;; layer ported over from the vimrc. It is read into init.el via
;; `builtins.readFile` from emacs.nix (kept separate from the main
;; init.el string so it can be edited as plain Elisp).
;;
;; Assumes evil, evil-collection, general, and which-key are already
;; loaded and configured by the time this file's contents run (i.e.
;; it should be spliced in AFTER the evil-mode / general setup in
;; init.el).

;; ============================================================
;; C. SETTINGS (vimrc `set` lines)
;; ============================================================

(setq-default indent-tabs-mode nil)   ;; expandtab
(setq-default tab-width 4)            ;; tabstop
(setq-default evil-shift-width 4)     ;; shiftwidth (Evil's analogue; also see below)

;; ignorecase -- Evil's search/substitute case-folding
(setq evil-ex-search-case 'insensitive)
(setq case-fold-search t)

;; hlsearch / incsearch -- on by default in Evil, but made explicit
(setq evil-search-highlight-persist t)
(setq evil-incsearch t)

;; scrolloff=0 -- vim default is actually 0 too, but your rc says it
;; explicitly, so mirroring it explicitly here (Evil's is `scroll-margin`)
(setq scroll-margin 0)

;; smartindent -- closest built-in equivalent; real "smart" indenting in
;; Emacs is more properly handled per-major-mode (e.g. via electric-indent
;; and each mode's indent function), so this is a partial mapping, not a
;; literal 1:1 -- flagging rather than pretending it's equivalent.
(electric-indent-mode 1)

;; swapfile/backup directory -- redirect Emacs' own auto-save/backup files
;; the same way your vimrc redirected .vim swap/backup dirs
(let ((autosave-dir (expand-file-name "~/.emacs.d/autosaves/")))
  (make-directory autosave-dir t)
  (setq backup-directory-alist `((".*" . ,autosave-dir)))
  (setq auto-save-file-name-transforms `((".*" ,autosave-dir t))))

;; ============================================================
;; B. CLIPBOARD (system clipboard interop)
;; ============================================================

;; Emacs syncs the system clipboard by default via `select-enable-clipboard`
;; (on for GUI and most terminal setups already), so most of the vimrc's
;; explicit "+/"* register gymnastics is unnecessary -- normal yank/paste
;; (y / p, or M-w / C-y outside Evil) already round-trips through the
;; system clipboard. Keeping two explicit bindings that mirror your most
;; habitual ones:

;; Copy WORD under cursor to system clipboard (vimrc: ,yy -> "+yiW)
;; [marked SNAPPY: bound directly, not through general's "," prefix]
(define-key evil-normal-state-map (kbd ", y y")
  (lambda () (interactive)
    (let ((bounds (bounds-of-thing-at-point 'word)))
      (when bounds
        (evil-yank (car bounds) (cdr bounds))))))

;; Copy whole buffer to system clipboard (vimrc: YY -> :%y+)
;; [already snappy: bound directly, no general prefix involved]
(evil-define-key 'normal 'global "YY"
  (lambda () (interactive) (evil-yank (point-min) (point-max))))

;; ============================================================
;; A. CORE EDITING / MOVEMENT MUSCLE MEMORY
;; ============================================================

;; --- Escape substitute: ,j / ,J everywhere (bound directly on state
;; keymaps, NOT through general's "," prefix, so it stays instant --
;; see conversation notes on leader latency) ---
(dolist (map (list evil-insert-state-map
                    evil-visual-state-map
                    evil-replace-state-map
                    evil-ex-completion-map))   ;; command-line (ex) equivalent
  (define-key map (kbd ", j") #'evil-normal-state)
  (define-key map (kbd ", J") #'evil-normal-state))

;; --- Save: ,. in normal and insert (constantly-used one) ---
(define-key evil-normal-state-map (kbd ", .") #'save-buffer)
(define-key evil-insert-state-map (kbd ", .")
  (lambda () (interactive) (save-buffer)))  ;; stays in insert state, unlike vimrc's <C-O>:up

;; --- C-l: clear search highlight, then redraw/recenter (vimrc behavior) ---
(define-key evil-normal-state-map (kbd "C-l")
  (lambda () (interactive) (evil-ex-nohighlight) (recenter)))

;; --- Space: fold toggle (za). Note: Emacs has no single native fold
;; engine like vim's; this dispatches to whatever the buffer is using --
;; org's own folding in org-mode, hs-minor-mode for code (needs
;; `(hs-minor-mode 1)` enabled in the buffer/mode), outline-minor-mode
;; elsewhere. `evil-toggle-fold` already handles this dispatch. ---
(define-key evil-normal-state-map (kbd "SPC") #'evil-toggle-fold)

;; --- H / L: vimrc repurposes these from "screen top/bottom" to
;; "first/last non-blank char of line" (^ / g_), and pushes the
;; original screen-position behavior onto gH / gL. Operator-pending
;; mode gets the inverse mapping, matching the vimrc's onoremap lines. ---
(evil-define-key '(normal visual) 'global
  "H" #'evil-first-non-blank
  "L" #'evil-last-non-blank
  "gH" #'evil-window-top
  "gL" #'evil-window-bottom)
(evil-define-key 'operator 'global
  "H" #'evil-beginning-of-line
  "L" #'evil-end-of-line
  "gH" #'evil-first-non-blank
  "gL" #'evil-last-non-blank)

;; --- tt / TT: recenter line to top/bottom of window (dupes of zt/zb,
;; which Evil already binds -- these are just faster to reach) ---
(evil-define-key 'normal 'global
  "tt" #'evil-scroll-line-to-top
  "TT" #'evil-scroll-line-to-bottom)

;; --- gg / gG: repurposed to changelist navigation, matching the vimrc
;; (,gg gets you the old "go to first line" back on demand). NOTE: this
;; requires the `goto-chg` package -- Evil's g;/g, motions error out
;; without it, and it isn't currently in emacs.nix's extraPackages. Add
;; `goto-chg` to the extraPackages list before this will work. ---
(evil-define-key 'normal 'global
  "gg" #'evil-goto-last-change
  "gG" #'evil-goto-last-change-reverse)
(general-define-key
 :states '(normal visual emacs)
 :prefix ","
 "gg" #'evil-goto-first-line)

;; --- Alt-Up / Alt-Down: same changelist jumps, bound to arrow keys so
;; OS key-repeat lets you "reel" back through several changes by holding
;; the key, instead of re-typing gg/gG (or a numeric count) each time ---
(evil-define-key 'normal 'global
  (kbd "M-<up>")   #'evil-goto-last-change
  (kbd "M-<down>") #'evil-goto-last-change-reverse)

;; --- Change foldlevel with Left/Right, echoing the resulting level ---
(evil-define-key 'normal 'global
  (kbd "<right>") (lambda () (interactive)
                     (evil-open-fold) (recenter)
                     (message "foldlevel: %s" (current-indentation)))
  (kbd "<left>")  (lambda () (interactive)
                     (evil-close-fold) (recenter)
                     (message "foldlevel: %s" (current-indentation))))

;; --- Left/Right, ORG-MODE SPECIFIC VARIANT: overrides the generic global
;; binding above specifically inside Org buffers (evil-org-mode-map is a
;; minor-mode keymap, so it shadows the global one automatically -- same
;; trick as the SPC/org-cycle fix). Uses Org's own subtree-visibility
;; commands rather than the generic evil-open-fold/close-fold dispatch.
;; Falls back to the pre-9.6 Org function names if the newer org-fold-*
;; API isn't present, so this works across Org versions. ---
(with-eval-after-load 'evil-org
  (evil-define-key 'normal evil-org-mode-map
    (kbd "<right>") (lambda () (interactive)
                       (if (fboundp 'org-fold-show-subtree)
                           (org-fold-show-subtree)
                         (org-show-subtree))
                       (message "Org: subtree shown"))
    (kbd "<left>")  (lambda () (interactive)
                       (if (fboundp 'org-fold-hide-subtree)
                           (org-fold-hide-subtree)
                         (outline-hide-subtree))
                       (message "Org: subtree hidden"))))

;; --- Jump between marks (Evil already binds these; kept as faster
;; arrow-key aliases matching the vimrc) ---
(evil-define-key 'normal 'global
  (kbd "C-<up>")   #'evil-previous-mark   ; vim: [`
  (kbd "C-<down>") #'evil-next-mark)      ; vim: ]`

;; --- Quickfix-equivalent (compile/grep results) navigation ---
(evil-define-key 'normal 'global
  (kbd "S-M-<right>") (lambda () (interactive) (next-error) (recenter)))
(evil-define-key 'normal 'global
  (kbd "S-M-<left>")  (lambda () (interactive) (previous-error) (recenter)))

;; --- n / N: search next/prev, recentered (vimrc's "nzz"/"Nzz") ---
(evil-define-key 'normal 'global
  "n" (lambda () (interactive) (evil-search-next) (recenter))
  "N" (lambda () (interactive) (evil-search-previous) (recenter)))

;; --- * / #: highlight all occurrences of the symbol under point WITHOUT
;; moving the cursor, and report the match count -- n/N then jump to the
;; nearest match from wherever you already are. This sets the actual
;; search pattern/direction (not just a cosmetic flash), so it behaves
;; like vim's hlsearch: highlight now, navigate on your own terms.
;; CAVEAT: `evil-ex-search-activate-highlight` is a lesser-documented,
;; semi-internal Evil function (not part of its stable public API) --
;; it's the right tool for this, but flagging that it's worth testing
;; carefully rather than assuming rock-solid stability across Evil
;; versions. ---
(defun my/evil-search-word-highlight (&optional backward)
  "Highlight all occurrences of the symbol at point without moving
the cursor, and report how many matches exist."
  (interactive)
  (let ((word (thing-at-point 'symbol t)))
    (if (not word)
        (message "No word under cursor")
      (let* ((regexp (regexp-quote word))
             (pattern (evil-ex-make-search-pattern regexp)))
        (setq evil-ex-search-pattern pattern
              evil-ex-search-direction (if backward 'backward 'forward))
        (evil-ex-search-activate-highlight pattern)
        (message "%d matches for \"%s\""
                 (how-many regexp (point-min) (point-max))
                 word)))))
(evil-define-key 'normal 'global
  "*" (lambda () (interactive) (my/evil-search-word-highlight nil))
  "#" (lambda () (interactive) (my/evil-search-word-highlight t)))

;; --- Toggle ignorecase on the fly ---
(evil-define-key 'normal 'global
  (kbd ", i c")
  (lambda () (interactive)
    (setq case-fold-search (not case-fold-search))
    (message "case-fold-search: %s" case-fold-search)))

;; --- Window management ---
(evil-define-key 'normal 'global
  (kbd "M-m")   (lambda () (interactive) ;; maximize current window
                  (delete-other-windows))
  (kbd "M-n")   #'balance-windows          ;; equalize split sizes
  (kbd "S-M-m") (lambda () (interactive)   ;; go to next window + maximize
                  (other-window 1) (delete-other-windows)))

;; --- Tabs (vim's :tabe / tab list, roughly). Emacs' native tab-bar-mode
;; is the closest equivalent -- each "tab" holds its own window layout,
;; not just a single buffer, which is a bit more powerful than vim's tabs
;; but works fine used the same way. Not currently enabled anywhere in
;; emacs.nix, so turning it on here since it's what these bindings need. ---
(tab-bar-mode 1)
(setq tab-bar-show 1)   ;; only show the tab bar once there's >1 tab, not always

(evil-define-key 'normal 'global
  (kbd "C-S-<prior>") #'tab-bar-move-tab-backward
  (kbd "C-S-<next>")  #'tab-bar-move-tab)

(general-define-key
 :states '(normal visual emacs)
 :prefix ","
 ;; Open the current file in a new tab (vimrc: ,te -> :tabe %)
 "te" #'find-file-other-tab
 ;; New empty tab (vimrc: ,is was tabe + jump-to-def; that part doesn't
 ;; translate directly, so this is just the "new tab" half)
 "tn" #'tab-new
 "tc" #'tab-close
 "tl" #'tab-next)

;; --- cd to current file's directory ---
(evil-define-key 'normal 'global
  "cd" (lambda () (interactive)
         (cd (file-name-directory (or buffer-file-name default-directory)))
         (message "cwd: %s" default-directory)))

;;; vim-migration.el ends here



; __ ;
; but never actually triggered to load.

(use-package orderless
  :custom
  (completion-styles '(orderless basic))
  (completion-category-overrides '((file (styles basic partial-completion)))))

; :custom sets completion-styles to include the symbol 'orderless — but it doesn't actually load orderless.el. Without :demand (or some other trigger like :bind/:hook), use-package defers loading until something explicitly requires the package, and nothing here does. orderless only becomes a real, usable completion style once its file has actually loaded and registered itself in completion-styles-alist — so right now, completion-styles is quietly pointing at a style that was never activated, and everything silently falls back to basic (plain prefix/substring matching), which matches exactly what you saw: it works, just not fuzzy.

; The fix — add :demand t to force it to load immediately at startup rather than waiting for a trigger that never comes:

(use-package orderless
  :demand t
  :custom
  (completion-styles '(orderless basic))
  (completion-category-overrides '((file (styles basic partial-completion)))))

; This is a fix to emacs.nix itself (not the migration file) — and it's a nice find, since it means fuzzy matching has probably been silently inactive across all your completion (file-finding, buffer-switching, everything through vertico), not just theme-picking. Worth applying regardless of how the vimrc conversion goes.

; ...

; What you want is a third built-in style called orderless-flex, which does exactly the subsequence matching you're describing — each character of your input just needs to appear somewhere in the candidate, in order, with anything allowed in between. That's the flx/Helm-style "fuzzy" people usually mean by the term. The fix, on top of the :demand t from before:

(use-package orderless
  :demand t
  :custom
  (completion-styles '(orderless basic))
  (orderless-matching-styles '(orderless-literal orderless-regexp orderless-flex))
  (completion-category-overrides '((file (styles basic partial-completion)))))

; - consult-line, consult-outline and friends cover helm-occur and helm-swoop.
; - embark covers Helm's "act on the selected candidate" menu.
; - consult-theme gave you live preview, which Helm's theme picker doesn't do out of the box.
; - orderless with the flex style gives you Helm-style fuzzy matching.


; A correction to my earlier orderless diagnosis. I told you :demand t was needed because orderless was never loading, so everything silently fell back to basic. I overstated that. As far as I know, orderless registers its completion style through an autoload, so it likely worked without :demand. The real reason conthe didn't match is the one I gave afterwards: the default matching styles are only literal and regexp, with no flex. The line that actually fixes your problem is:

(orderless-matching-styles '(orderless-literal orderless-regexp orderless-flex))



; __ ;
; Collisions with this version of emacs.nix:

; - ,tt is already my/run-tests. My ,te/,tn/,tc/,tl don't clash, but remember it when we port the vimrc's translate bindings, since ,tt and ,tl are used there.
; - <f5> is already consult-theme. ,co sits alongside it.
; - orderless is declared twice (lines 722 and 1362). Put the orderless-matching-styles line in just one of them. I also retract the :demand t advice, which I think was wrong.
; - The (add-hook 'org-mode-hook #'evil-org-mode) fix is still missing. Your SPC and the Org Left/Right bindings need it.

; Mistakes in my earlier file, to fix before you test it. I can't run Emacs here, so these are from how Emacs keymaps work. Check them first when you test.

; - ,j, ,J and ,. in insert state would break every comma you type. Binding , as a prefix in evil-insert-state-map makes Emacs wait for a second key, and , SPC becomes an undefined sequence. Vim falls back after a timeout; Emacs doesn't. The proper tool is evil-escape, which you'd add to extraPackages:

(use-package evil-escape
  :init (setq evil-escape-key-sequence ",j"
              evil-escape-delay 0.15)
  :config (evil-escape-mode 1))

;   It takes the place of my ,j block, and I'd drop ,J. Insert-mode ,. has no safe equivalent. Normal-mode ,. is fine.

; - My "snappy" reasoning doesn't hold. I said general's prefix adds overhead compared with direct define-key. I have no evidence of that, and both are plain keymap lookups. So the [SNAPPY] markers are harmless but won't fix anything. I don't know what caused your delay. When you test, try turning which-key-mode off to see if it changes, and remember that ,mm also pays mu4e's first-load cost.
; - cd, tt/TT and YY likely break c, t, T and Y. Once c is a prefix, cw probably stops working, and tx likewise. After loading, test cw and tx first. My suggested fix is ,cd, dropping tt/TT (zt/zb already exist), and ,yb for yanking the buffer. H, L, n, N, *, # and the g… bindings are fine.
; - goto-chg is probably already installed. I said you needed to add it, but I believe Evil declares it as a dependency, so Nix likely pulls it in. Check with M-x describe-function RET goto-last-change.
; - Some key names may not match, especially under -nw. In Emacs, Alt+Shift+m is usually named M-M, so (kbd "S-M-m") probably doesn't match. I'd bind M-M. Terminals often can't tell C-<up>, S-M-<right> or C-S-<prior> apart. Press C-h k and then the key to see its real name.

; Want me to post the whole file again inline with these fixes folded in? I'd use ,cd, ,yb, no tt/TT, and evil-escape for ,j, unless you'd rather choose differently.

