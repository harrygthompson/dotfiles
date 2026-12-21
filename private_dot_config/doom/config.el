                                        ; $DOOMDIR/config.el -*- lexical-binding: t; -*-

;; Place your private configuration here! Remember, you do not need to run 'doom
;; sync' after modifying this file!


;; Some functionality uses this to identify you, e.g. GPG configuration, email
;; clients, file templates and snippets. It is optional.
;; (setq user-full-name "John Doe"
;;       user-mail-address "john@doe.com")
;; Doom exposes five (optional) variables for controlling fonts in Doom:
;;
;; - `doom-font' -- the primary font to use
;; - `doom-variable-pitch-font' -- a non-monospace font (where applicable)
;; - `doom-big-font' -- used for `doom-big-font-mode'; use this for
;;   presentations or streaming.
;; - `doom-symbol-font' -- for symbols
;; - `doom-serif-font' -- for the `fixed-pitch-serif' face
;;
;; See 'C-h v doom-font' for documentation and more examples of what they
;; accept. For example:
;;
;; (setq doom-font (font-spec :family "Fira Code" :size 12 :weight 'semi-light)
;;      doom-variable-pitch-font (font-spec :family "Fira Sans" :size 13))
;; If you or Emacs can't find your font, use 'M-x describe-font' to look them
;; up, `M-x eval-region' to execute elisp code, and 'M-x doom/reload-font' to
;; refresh your font settings. If Emacs still can't find your font, it likely
;; wasn't installed correctly. Font issues are rarely Doom issues!

;; There are two ways to load a theme. Both assume the theme is installed and
;; available. You can either set `doom-theme' or manually load a theme with the
;; `load-theme' function. This is the default:
;;(setq doom-theme 'doom-one)
;; Specify both a dark and light theme, like so and Doom will choose which one
;; to load based on your system light/dark setting:
;;
(setq doom-theme '(doom-tokyo-night . doom-feather-light))   ; (DARK . LIGHT)

;; If you want more pro-active theme switching based on OS light/dark mode, look
;; up the `auto-dark' package.

;; This determines the style of line numbers in effect. If set to `nil', line
;; numbers are disabled. For relative line numbers, set this to `relative'.
(setq display-line-numbers-type nil)


;; If you use `org' and don't want your org files in the default location below,
;; change `org-directory'. It must be set before org loads!
(setq org-directory "~/org/")
(setq org-cite-global-bibliography '("~/Documents/Bibliography/Zotero.bib"))
(setq org-agenda-files '("~/org/todo.org"))
(setq org-pretty-entities t)
(setq org-hide-emphasis-markers t)


;; Whenever you reconfigure a package, make sure to wrap your config in an
;; `with-eval-after-load' block, otherwise Doom's defaults may override your
;; settings. E.g.
;;
;;   (with-eval-after-load 'PACKAGE
;;     (setq x y))
;;
;; The exceptions to this rule:
;;
;;   - Setting file/directory variables (like `org-directory')
;;   - Setting variables which explicitly tell you to set them before their
;;     package is loaded (see 'C-h v VARIABLE' to look them up).
;;   - Setting doom variables (which start with 'doom-' or '+').
;;
;; Here are some additional functions/macros that will help you configure Doom.
;;
;; - `load!' for loading external *.el files relative to this one
;; - `add-load-path!' for adding directories to the `load-path', relative to
;;   this file. Emacs searches the `load-path' when you load packages with
;;   `require' or `use-package'.
;; - `map!' for binding new keys
;;
;; To get information about any of these functions/macros, move the cursor over
;; the highlighted symbol at press 'K' (non-evil users must press 'C-c c k').
;; This will open documentation for it, including demos of how they are used.
;; Alternatively, use `C-h o' to look up a symbol (functions, variables, faces,
;; etc).
;;
;; You can also try 'gd' (or 'C-c c d') to jump to their definition and see how
;; they are implemented.
(after! langtool
  (setq langtool-bin nil
        langtool-java-classpath nil
        langtool-language-tool-jar "/usr/share/languagetool/languagetool-commandline.jar"))

(use-package! org-roam-ui
  :after org-roam
  :config
  (setq org-roam-ui-sync-theme t
        org-roam-ui-follow t
        org-roam-ui-update-on-save t
        org-roam-ui-open-on-start t))

;;; Bib stuff

(setq org-cite-csl-styles-dir "~/Documents/Bibliography/CSLFiles")

(setopt bibtex-completion-bibliography '("~/Documents/Bibliography/Zotero.bib")
        bibtex-completion-library-path '("~/Documents/Bibliography/PDFS+XOPPS/"))

(setopt citar-bibliography '("~/Documents/Bibliography/Zotero.bib")
        citar-library-paths '("~/Documents/Bibliography/PDFS+XOPPS/"))

(setq citar-open-entry-function 'citar-open-entry-in-zotero)

;;; Habits and agenda

(after! org
  (add-to-list 'org-modules 'org-habit t)

  (setq org-agenda-span 'week
        org-agenda-start-day nil
        org-deadline-warning-days 0
        org-agenda-sorting-strategy
        '((agenda time-up priority-down category-keep)
          (todo priority-down category-keep)
          (tags priority-down category-keep)
          (search category-keep))
        org-clock-mode-line-total 'today))

(setq shell-file-name (executable-find "bash"))

(defvar my/org-backup-script (expand-file-name "~/shell-scripts/org-roam-backup.sh")
  "Path to the git auto-backup script.")

(defvar my/org-backup-delay 30
  "Idle seconds to wait after the last roam DB update before backing up.")

(defvar my/org-backup-timer nil)

(defun my/org-backup-run ()
  "Run the backup script asynchronously, unless one is already running."
  (unless (get-process "org-backup")
    (make-process
     :name "org-backup"
     :buffer (get-buffer-create " *org-backup*")
     :command (list my/org-backup-script)
     :noquery t
     :sentinel (lambda (proc _event)
                 (when (and (eq (process-status proc) 'exit)

                            (/= (process-exit-status proc) 0))
                   (message "org-backup failed (%d): %s"
                            (process-exit-status proc)
                            (string-trim
                             (with-current-buffer (process-buffer proc)
                               (buffer-string)))))))))
(defun my/org-backup-schedule (&rest _)
  "Debounce: restart the idle timer on every roam DB update."
  (when (timerp my/org-backup-timer)
    (cancel-timer my/org-backup-timer))
  (setq my/org-backup-timer
        (run-with-idle-timer my/org-backup-delay nil #'my/org-backup-run)))

(after! org-roam
  (advice-add 'org-roam-db-update-file :after #'my/org-backup-schedule))

(setq-default vterm-shell "/usr/bin/fish")
(setq-default explicit-shell-file-name "/usr/bin/fish")

(set-popup-rule! "^\\*eshell"
  :side 'bottom
  :size 0.35
  :select t
  :quit nil
  :ttl nil)

(map! :leader
      :desc "Open eshell" "e" (lambda () (interactive) (eshell t)))
;;; PDF tools

(after! pdf-view
  (add-hook 'pdf-view-mode-hook #'pdf-view-themed-minor-mode))
