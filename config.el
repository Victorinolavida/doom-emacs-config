;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-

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
;;(setq doom-font (font-spec :family "Fira Code" :size 12 :weight 'semi-light)
;;      doom-variable-pitch-font (font-spec :family "Fira Sans" :size 13))
;;
;; If you or Emacs can't find your font, use 'M-x describe-font' to look them
;; up, `M-x eval-region' to execute elisp code, and 'M-x doom/reload-font' to
;; refresh your font settings. If Emacs still can't find your font, it likely
;; wasn't installed correctly. Font issues are rarely Doom issues!

;; There are two ways to load a theme. Both assume the theme is installed and
;; available. You can either set `doom-theme' or manually load a theme with the
;; `load-theme' function. This is the default:
(setq doom-theme 'doom-one)

;; This determines the style of line numbers in effect. If set to `nil', line
;; numbers are disabled. For relative line numbers, set this to `relative'.
;; NOTE: set once, below in the CONFIGS section, to `relative'.

;; If you use `org' and don't want your org files in the default location below,
;; change `org-directory'. It must be set before org loads!
(setq org-directory "~/org/")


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

;;; CONFIGS
;;;
;;;
(map! :n "C-a" #'mark-whole-buffer)
(setq display-line-numbers-type 'relative)

;;; LSP -- init.el enables `(lsp +eglot)', so this is eglot, not lsp-mode.
;;
;; The old `lsp-*' settings here were inert (lsp-mode isn't installed), and all
;; of them describe UIs eglot simply doesn't implement, so they were already
;; "off" by construction:
;;
;;   lsp-enable-symbol-highlighting -> deliberately NOT ported. Eglot's
;;                                     equivalent is refusing
;;                                     :documentHighlightProvider, but porting
;;                                     it faithfully is what finally made the
;;                                     setting bite: symbol highlighting had
;;                                     been on all along under eglot, and
;;                                     turning it off was an unwanted change.
;;   lsp-ui-doc-enable              -> eglot has no hover popup; Doom's +eglot.el
;;                                     already sets eglot-auto-display-help-buffer nil
;;   lsp-lens-enable                -> eglot has no code lens support at all
;;   lsp-headerline-breadcrumb-*    -> eglot has no headerline breadcrumb
;;   lsp-modeline-diagnostics-*     -> diagnostics go to flycheck, not the modeline
;;   lsp-completion-show-kind       -> kind icons come from `kind-icon', which Doom
;;                                     only loads for (corfu +icons); we use
;;                                     (corfu +orderless), so already absent
(after! eglot
  ;; gopls emits a steady stream of $/progress notifications while indexing;
  ;; each one churns the modeline. Nothing here acts on them.
  (setq eglot-report-progress nil)

  ;; Eglot 29.4 has no basedpyright entry -- its Python list is pylsp / pyls /
  ;; pyright-langserver / jedi-language-server / ruff-lsp (eglot.el:189), none of
  ;; which are installed. basedpyright is, so register it explicitly.
  (add-to-list 'eglot-server-programs
               '((python-mode python-ts-mode)
                 . ("basedpyright-langserver" "--stdio")))

  ;; Inline (inlay) hints. Eglot already turns `eglot-inlay-hints-mode' on for
  ;; every managed buffer (eglot.el:1943) and self-disables when the server
  ;; lacks :inlayHintProvider, so no hook is needed -- but gopls and
  ;; basedpyright both advertise the capability while emitting nothing until
  ;; each hint category is switched on in the workspace config.
  (setq-default eglot-workspace-configuration
                '(:gopls (:hints (:assignVariableTypes t
                                  :compositeLiteralFields t
                                  :compositeLiteralTypes t
                                  :constantValues t
                                  :functionTypeParameters t
                                  :parameterNames t
                                  :rangeVariableTypes t))
                  ;; NOTE: basedpyright reads `inlayHints' directly off the
                  ;; "basedpyright" section (alongside disableLanguageServices,
                  ;; useTypingExtensions, ...) -- it is NOT nested under
                  ;; `analysis' the way the pyright/VS Code docs suggest.
                  :basedpyright (:inlayHints (:variableTypes t
                                              :callArgumentNames t
                                              :functionReturnTypes t
                                              :genericTypes :json-false)))))

;;; Formatting on save
;;
;; `(format +onsave +lsp)' routes formatting through the LSP server when it
;; advertises a formatting provider -- that covers Go (gopls). It does NOT
;; cover Python: basedpyright has no formatting provider, so
;; `+format-with-lsp-toggle-h' switches itself off and apheleia falls back to
;; its default for python-mode, which is `black' -- not installed here. Point
;; it at ruff, which is.
(after! apheleia
  (setf (alist-get 'python-mode apheleia-mode-alist) '(ruff-isort ruff)
        (alist-get 'python-ts-mode apheleia-mode-alist) '(ruff-isort ruff)))

;; gofmt (and gopls' formatter) will not add or remove imports, so
;; format-on-save alone leaves imports stale. Ask the server for the
;; `source.organizeImports' code action before each save instead.
;; NOTE: this is a second *synchronous* gopls round-trip per save, on top of
;; the one `(format +onsave +lsp)' already makes to format the buffer
;; (`+format--with-eglot' requests without `:deferred'). The `buffer-modified-p'
;; guard keeps it from firing for callers that save an unmodified buffer.
(defun +go-organize-imports-h ()
  (when (and (bound-and-true-p eglot--managed-mode)
             (buffer-modified-p))
    (ignore-errors
      (eglot-code-actions nil nil "source.organizeImports" t))))

(add-hook! '(go-mode-hook go-ts-mode-hook)
  (add-hook 'before-save-hook #'+go-organize-imports-h nil t))

;; NOTE: debugging is dape, not dap-mode (`:tools debugger' ships dape in this
;; Doom version). Doom already binds it under `SPC d' -- see the debugger
;; module's +evil-bindings; no custom keymap needed here.


;; Keep the cursor vertically centered, like vim's `scrolloff=999'.
;; `scroll-margin' is clamped by `maximum-scroll-margin' (Doom defaults it to
;; 0.25), so raising the margin alone does nothing -- 0.5 is what lets the
;; margin actually reach the middle of the window.
;; `scroll-conservatively' must not be left at Doom's 10: below 101 Emacs only
;; scrolls minimally when point lands within that many lines, and recenters
;; otherwise -- which fights the margin. Both 0 and 101 put point in the same
;; place here, but they take different redisplay paths:
;;
;;   0   -> "always recenter point if it moves off screen" (per its docstring).
;;          Since the half-window margin is violated on *every* vertical move,
;;          this recenters -- a full window re-layout -- once per keystroke.
;;   101 -> ">100 means never recenter, always scroll just enough to bring
;;          point into view". "Into view" respects `scroll-margin', so the
;;          minimal scroll is exactly the one that re-centers point: identical
;;          result, but redisplay can reuse the existing glyph matrix.
(setq scroll-margin 99999
      maximum-scroll-margin 0.5
      scroll-conservatively 101
      scroll-preserve-screen-position t)

;; `relative' line numbers repaint the whole number column on every cursor
;; move. `grow-only' at least stops the column from re-measuring its width each
;; redisplay. (Add `display-line-numbers-width 3' too if the column visibly
;; jitters -- that pins a minimum width at the cost of a wider gutter in short
;; files.)
(setq-default display-line-numbers-grow-only t)

;; Make treemacs track the file you're editing.
;;
;; Two things kept it pinned to whatever project the *perspective* was created
;; with: Doom disables `treemacs-follow-mode' by default (ui/treemacs/config.el
;; :37, "too disruptive/jarring for a default"), and `treemacs-persp' binds a
;; treemacs workspace to each Doom perspective, persisted across restarts in
;; .local/cache/treemacs-persist.
;;
;; `treemacs-project-follow-mode' opts out of the workspace model entirely --
;; it shows the current project and *only* the current project, refreshed on an
;; idle timer. That means no multi-project trees and no per-perspective
;; workspaces; the persist file stops mattering. Trade accepted: the tree
;; matching the buffer is worth more here than manual multi-project setups.
(after! treemacs
  (treemacs-project-follow-mode +1))

(after! evil
  (setq line-move-visual nil)
  (setq evil-respect-visual-line-mode nil))

;; NOTE: do NOT advise `evil-scroll-down'/`evil-scroll-up' to get centering.
;; They are not line-move commands -- they call `scroll-up'/`scroll-down' with
;; `scroll-preserve-screen-position' bound to 'always, and Emacs detects a
;; *consecutive* scroll via the `scroll-command' property on both `this-command'
;; and `last-command' (see `(put 'evil-scroll-down 'scroll-command t)' in
;; evil-commands.el). Setting `this-command' in advice is also redundant:
;; `evil-ensure-column' (evil-common.el) already does exactly that internally.
