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

;; NOTE: `doom-theme', `display-line-numbers-type' and `org-directory' are set
;; further down in this file; the duplicate definitions that used to be here
;; were dead assignments.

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


;; (setq doom-font (font-spec :family "Terminess Nerd Font" :size 25 :weight 'medium)
;;       doom-variable-pitch-font (font-spec :family "Terminess Nerd Font" :size 25))



;; Setting `doom-theme' is enough — Doom loads it during UI init. Do NOT also
;; call `load-theme' here or the theme is loaded twice. `catppuccin-flavor' must
;; be set before that happens; changing it later needs `M-x catppuccin-reload'.
(setq catppuccin-flavor 'macchiato) ; or 'frappe 'latte, 'macchiato, or 'mocha
(setq doom-theme 'catppuccin)
;; Transparency. On emacs-mac (this build) `alpha' dims text along with the
;; background, and `alpha-background' — which would fade only the background —
;; is X11/PGTK-only in Emacs 29. So keep it subtle: 95 is a hint of see-through
;; without washing out the foreground.
(set-frame-parameter (selected-frame) 'alpha '(95 95))
(add-to-list 'default-frame-alist '(alpha 95 95))

;; This determines the style of line numbers in effect. If set to `nil', line
;; numbers are disabled. For relative line numbers, set this to `relative'.
(setq display-line-numbers-type 'relative)

;; If you use `org' and don't want your org files in the default location below,
;; change `org-directory'. It must be set before org loads!
(setq org-directory "~/org/")

;; Better debugging
(use-package! dape)

;;; ---------------------------------------------------------------------------
;;; PATH — GUI Emacs.app does NOT inherit your shell PATH.
;;; Without this, gopls (~/go/bin) and typescript-language-server (fnm) are
;;; invisible to Emacs when launched from Finder/Spotlight/Raycast.
;;; `doom env' is the primary fix; this keeps things working if it goes stale.
;;; ---------------------------------------------------------------------------
(dolist (dir (list (expand-file-name "~/go/bin")
                   ;; fnm's `default' alias is stable; the fnm_multishells paths
                   ;; in your interactive $PATH are per-shell and disappear.
                   (expand-file-name "~/.local/share/fnm/aliases/default/bin")
                   (expand-file-name "~/.cargo/bin")
                   "/opt/homebrew/bin"))
  (when (file-directory-p dir)
    (add-to-list 'exec-path dir)          ; `add-to-list' already dedupes
    ;; ...but $PATH is a plain string, so guard it or every `doom/reload'
    ;; prepends another copy.
    (unless (member dir (split-string (getenv "PATH") path-separator t))
      (setenv "PATH" (concat dir path-separator (getenv "PATH"))))))


;;; ---------------------------------------------------------------------------
;;; lsp-mode — language-agnostic settings
;;; No `require'. Doom's `+lsp' flags already attach `lsp!' to each mode's
;;; -local-vars-hook, which runs *after* dir-locals so per-project `lsp-*'
;;; settings apply. `after!' keeps startup lazy.
;;; ---------------------------------------------------------------------------
(after! lsp-mode
  (setq lsp-idle-delay 0.3                    ; snappier diagnostics/highlights
        lsp-log-io nil                        ; big perf win; flip to t to debug
        lsp-headerline-breadcrumb-enable nil
        lsp-signature-render-documentation nil
        lsp-enable-symbol-highlighting t
        lsp-enable-suggest-server-download t  ; offer to install missing servers
        lsp-inlay-hint-enable t)              ; per-server hints configured below

  ;; File watchers choke on big repos. Raise the ceiling and ignore build junk.
  (setq lsp-file-watch-threshold 8000)
  (dolist (re '("[/\\\\]node_modules\\'"
                "[/\\\\]\\.next\\'"
                "[/\\\\]\\.turbo\\'"
                "[/\\\\]dist\\'"
                "[/\\\\]build\\'"
                "[/\\\\]target\\'"
                "[/\\\\]vendor\\'"
                "[/\\\\]\\.venv\\'"
                "[/\\\\]\\.mypy_cache\\'"
                "[/\\\\]\\.ruff_cache\\'"
                "[/\\\\]__pycache__\\'"))
    (add-to-list 'lsp-file-watch-ignored-directories re))

  ;; --- Go / gopls ---------------------------------------------------------
  ;; NOTE: `gopls.completeUnimported' was REMOVED from gopls (it is always on
  ;; now), so the old setting here was a no-op. These options still exist:
  (setq lsp-go-use-gofumpt t)
  (lsp-register-custom-settings
   '(("gopls.staticcheck"                  t t)
     ("gopls.usePlaceholders"              t t)
     ("gopls.analyses.unusedparams"        t t)
     ("gopls.analyses.nilness"             t t)
     ("gopls.analyses.unusedwrite"         t t)
     ("gopls.analyses.useany"              t t)
     ("gopls.hints.assignVariableTypes"    t t)
     ("gopls.hints.compositeLiteralFields" t t)
     ("gopls.hints.constantValues"         t t)
     ("gopls.hints.functionTypeParameters" t t)
     ("gopls.hints.parameterNames"         t t)
     ("gopls.hints.rangeVariableTypes"     t t)))

  ;; --- JS/TS inlay hints --------------------------------------------------
  (setq lsp-javascript-display-return-type-hints t
        lsp-javascript-display-parameter-type-hints t
        lsp-javascript-display-variable-type-hints t
        lsp-javascript-display-enum-member-value-hints t)

  ;; --- Python: ruff registers itself as an `:add-on?' client, so it layers on
  ;; top of the type checker rather than replacing it. No settings needed —
  ;; `lsp-ruff-server-command' already defaults to ("ruff" "server") and both
  ;; `lsp-ruff-advertize-organize-imports' and `-fix-all' already default to t.
  )


;;; Organize imports on save (Go via gopls, Python via ruff).
;;; Formatting itself is handled by `:editor format +onsave +lsp' (apheleia) —
;;; do NOT also add `lsp-format-buffer' to before-save-hook or the two will
;;; fight over the buffer.
;;;
;;; Only these two languages are on-save: gopls' and ruff's organizeImports are
;;; isort-style (sort + merge), so they can't surprise you. ts-ls' version also
;;; DROPS imports it considers unused, which is destructive while you're
;;; mid-edit — use `SPC c o' there instead.
(defun +lsp-organize-imports-h ()
  "Organize imports when an LSP server is attached to this buffer."
  (when (bound-and-true-p lsp-mode)
    (lsp-organize-imports)))

(add-hook! '(go-mode-hook go-ts-mode-hook
             python-mode-hook python-ts-mode-hook)
  (defun +lsp-init-organize-imports-on-save-h ()
    (add-hook 'before-save-hook #'+lsp-organize-imports-h nil t)))


;;; Python: basedpyright for types (pyright is not installed; basedpyright is).
;;; NOTE: must be set BEFORE lsp-pyright loads. That file bakes this value into
;;; its `lsp-dependency' and its custom-settings keys at load time, so an
;;; `after!' block runs too late — the client would still hunt for
;;; `pyright-langserver' and offer to npm-install it.
(setq lsp-pyright-langserver-command "basedpyright")


(after! lsp-ui
  (setq lsp-ui-sideline-enable t          ; Enable sideline diagnostics
        lsp-ui-sideline-show-diagnostics t ; Show LSP diagnostics inline
        lsp-ui-sideline-show-hover nil       ; Disable hover messages in sideline to avoid clutter
        lsp-ui-sideline-show-code-actions nil
        lsp-ui-doc-enable nil            ; eldoc in the echo area is less intrusive
        lsp-ui-doc-show-with-cursor nil
        lsp-ui-doc-show-with-mouse nil))

(setq treesit-language-source-alist
      '((tsx        . ("https://github.com/tree-sitter/tree-sitter-typescript" nil "tsx/src"))
        (typescript . ("https://github.com/tree-sitter/tree-sitter-typescript" nil "typescript/src"))
        (javascript . ("https://github.com/tree-sitter/tree-sitter-javascript"))
        (json       . ("https://github.com/tree-sitter/tree-sitter-json"))))

;; Grammars are NOT installed on startup: `treesit-install-language-grammar'
;; shells out to git + cc synchronously, which stalls (or errors out of) config
;; loading on a fresh machine. Install them on demand instead:
;;   M-x doom/install-treesit-grammars   (Doom's installer, covers every :lang)
;;   M-x treesit-install-language-grammar (one-off, uses the alist above)


;;; ---------------------------------------------------------------------------
;;; Emmet — expand `div.card>ul>li*3' into markup with TAB (insert state).
;;;
;;; `:lang web' already installs emmet and hooks it into html-mode, web-mode and
;;; css-mode. Those hooks predate the tree-sitter modes: with `+tree-sitter',
;;; .tsx/.jsx open in `tsx-ts-mode' and CSS in `css-ts-mode', and neither derives
;;; from the modes above — so emmet was silently absent in every React buffer.
;;; ---------------------------------------------------------------------------
(add-hook! '(tsx-ts-mode-hook typescript-ts-mode-hook js-ts-mode-hook
             css-ts-mode-hook html-ts-mode-hook)
           #'emmet-mode)

(after! emmet-mode
  ;; Expand `.card' to className= instead of class= in JSX/TSX. Doom sets
  ;; `emmet-expand-jsx-className?' on `rjsx-mode-hook', but that variable does
  ;; not exist in this emmet and rjsx-mode is no longer shipped; the real knob
  ;; is this list, whose default predates the tree-sitter modes.
  (dolist (mode '(tsx-ts-mode js-ts-mode))
    (add-to-list 'emmet-jsx-major-modes mode)))


;;; ---------------------------------------------------------------------------
;;; React/TS formatting — prettier, not typescript-language-server.
;;;
;;; `:editor format +lsp' turns on `+format-with-lsp-mode' whenever `+format-with'
;;; is nil, which routes format-on-save through ts-ls and ignores the project's
;;; .prettierrc. Naming apheleia's formatter explicitly keeps that off; apheleia
;;; runs prettier via npx, and `+javascript-npm-mode' puts node_modules/.bin on
;;; PATH so the project's own prettier wins over the homebrew one.
;;; ---------------------------------------------------------------------------
(setq-hook! '(tsx-ts-mode-hook typescript-ts-mode-hook) +format-with 'prettier-typescript)
(setq-hook! 'js-ts-mode-hook   +format-with 'prettier-javascript)
(setq-hook! 'json-ts-mode-hook +format-with 'prettier-json)
(setq-hook! 'css-ts-mode-hook  +format-with 'prettier-css)
(setq-hook! 'web-mode-hook     +format-with 'prettier)


;;; ---------------------------------------------------------------------------
;;; ESLint — ships with lsp-mode, no package needed. Registered as `:add-on? t',
;;; so it layers on top of ts-ls rather than replacing it, and its activation-fn
;;; matches on filename (.ts/.js/.jsx/.tsx/.html/.vue/.svelte), which means the
;;; tree-sitter modes are covered without any mode-list surgery.
;;;
;;; First use in a project prompts to download the vscode-eslint server (needs
;;; node, which you have) into `lsp-server-install-dir'; `lsp-eslint-server-command'
;;; prefers a local server if one already exists.
;;; ---------------------------------------------------------------------------
(after! lsp-mode
  (setq lsp-eslint-enable t
        ;; Prettier owns formatting (see `+format-with' above). The eslint
        ;; server advertises a formatter too; leaving it on gives two servers
        ;; claiming textDocument/formatting for the same buffer.
        lsp-eslint-format nil
        lsp-eslint-run "onType"
        ;; Don't nag in node_modules/dist/etc.
        lsp-eslint-warn-on-ignored-files nil
        ;; `M-x lsp-eslint-fix-all' stays available on demand.
        lsp-eslint-auto-fix-on-save nil))


;;; ---------------------------------------------------------------------------
;;; Tailwind CSS — class completion, hover previews of the generated CSS, and
;;; lint diagnostics.
;;;
;;; `lsp-tailwindcss-add-on-mode' MUST be set before the package loads: it is
;;; read at `lsp-register-client' time, and without it tailwind registers as a
;;; standalone client that competes with ts-ls instead of layering on top.
;;; Same failure mode as `lsp-pyright-langserver-command' above — hence `:init'.
;;;
;;; The server itself (tailwindcss-language-server) is installed by lsp-mode on
;;; first use. The client only activates in projects with a tailwind config.
;;; ---------------------------------------------------------------------------
(use-package! lsp-tailwindcss
  :when (modulep! :tools lsp)
  :init
  (setq lsp-tailwindcss-add-on-mode t)
  :config
  ;; Default major-mode list predates the tree-sitter modes.
  (dolist (mode '(tsx-ts-mode typescript-ts-mode js-ts-mode css-ts-mode html-ts-mode))
    (add-to-list 'lsp-tailwindcss-major-modes mode)))


;;; ---------------------------------------------------------------------------
;;; Imports — completion-driven, plus a bulk fixer.
;;;
;;; Accepting a completion candidate is already the main import mechanism: the
;;; server ships the `import ...' line as an additionalTextEdit, and
;;; `lsp-completion-enable-additional-text-edit' (t by default) applies it. That
;;; covers the case where you type a symbol you haven't imported yet.
;;;
;;; What it does NOT cover is pasted code — JSX pasted from elsewhere references
;;; a dozen components at once and no completion ever fires. ts-ls exposes a
;;; buffer-wide `source.addMissingImports.ts' action for exactly that.
;;; ---------------------------------------------------------------------------
(defun +lsp/add-missing-imports ()
  "Add every missing import in the current buffer (TS/JS via ts-ls).
Complements `lsp-organize-imports' (\\[lsp-organize-imports], `SPC c o'),
which sorts and prunes what is already there."
  (interactive)
  (unless (bound-and-true-p lsp-mode)
    (user-error "No LSP server attached to this buffer"))
  (condition-case nil
      (lsp-execute-code-action-by-kind "source.addMissingImports")
    (lsp-no-code-actions
     (message "Nothing to import (or this server has no addMissingImports action)"))))

(map! :leader
      :prefix ("c" . "code")
      :desc "LSP Add missing imports" "I" #'+lsp/add-missing-imports)

(after! lsp-mode
  ;; These are the upstream defaults; pinned here because auto-import silently
  ;; stops working if any of them drifts, and the failure looks like "completion
  ;; is broken" rather than "a setting changed".
  (setq lsp-completion-enable-additional-text-edit t  ; apply the import edit
        lsp-javascript-suggest-auto-imports t
        lsp-typescript-suggest-auto-imports t
        lsp-pyright-auto-import-completions t)

  ;; Import path style. "auto" lets tsserver pick the shortest form. Switch both
  ;; to "non-relative" if your tsconfig defines `paths' aliases and you want
  ;; `@/components/Foo' instead of `../../components/Foo'.
  (setq lsp-javascript-preferences-import-module-specifier "auto"
        lsp-typescript-preferences-import-module-specifier "auto"))


;;; ---------------------------------------------------------------------------
;;; xwidget-webkit — history navigation is FATAL on this machine.
;;;
;;; `H' (evil-collection), `<', or `b' in a webkit buffer calls
;;; `xwidget-webkit-back' -> `Fxwidget_webkit_goto_history' -> -[WKWebView goBack],
;;; which trips a RELEASE_ASSERT in macOS WebKit's FrameState destructor and
;;; SIGTRAPs the whole process. Confirmed from ~/Library/Logs/DiagnosticReports
;;; (Emacs 29.4, macOS 26.6): EXC_BREAKPOINT, faulting thread lisp-main.
;;;
;;; This is not catchable in Lisp — the abort happens inside WebKit, so Emacs
;;; dies with no chance to unwind and the session is lost. The only fix is to
;;; never reach the primitive. Forward-only viewing (`xwidget-webkit-browse-url'
;;; -> Fxwidget_webkit_goto_uri) is a different code path and is safe.
;;; ---------------------------------------------------------------------------
(defun +xwidget-webkit-history-disabled-a (&rest _)
  "Refuse to traverse xwidget-webkit history; it crashes Emacs on macOS."
  (interactive)
  (user-error "Disabled: xwidget history navigation SIGTRAPs Emacs on macOS — use eww (`l' goes back)"))

(after! xwidget
  (dolist (cmd '(xwidget-webkit-back
                 xwidget-webkit-forward
                 xwidget-webkit-browse-history))
    (advice-add cmd :override #'+xwidget-webkit-history-disabled-a)))


;;; ---------------------------------------------------------------------------
;;; eww — the browser that can't take Emacs down with it.
;;;
;;; `H'/`L' (evil-collection) are back/forward here, so the muscle memory that
;;; crashed xwidget above just works. `&' kicks the current page out to the
;;; system browser when a page genuinely needs JS.
;;; ---------------------------------------------------------------------------
(after! eww
  (setq eww-auto-rename-buffer 'title       ; else every page is *eww*
        ;; Doom's `:ui workspaces' uses perspectives, not `tab-bar-mode', so the
        ;; default `tab-bar' value would spawn tabs you never asked for.
        eww-browse-url-new-window-is-tab nil))

(after! shr
  (setq shr-use-colors nil   ; honor catppuccin instead of the page's own colors
        shr-max-width 100))  ; 120 is a long line to track back across

(defun +eww/open-in-webkit ()
  "Render the current eww page in xwidget-webkit.
For the occasional JS-driven page eww renders as soup. This is a fresh
forward-only load (`Fxwidget_webkit_goto_uri'), not history traversal, so it
avoids the WebKit crash documented above — but don't press `H' in there."
  (interactive)
  (if-let* ((url (or (plist-get eww-data :url) (thing-at-point 'url t))))
      (xwidget-webkit-browse-url url)
    (user-error "No URL at point or in this buffer")))

(map! :leader :prefix ("o" . "open")
      :desc "Browse the web (eww)" "w" #'eww)

;; Inside `after!' so `eww-mode-map' is guaranteed to exist when this runs.
(after! eww
  (map! :map eww-mode-map
        :n "W" #'+eww/open-in-webkit))


;;; ---------------------------------------------------------------------------
;;; xwidget-webkit — typing into page inputs.
;;;
;;; Only `xwidget-webkit-browse-url' carries an autoload cookie; the rest of
;;; xwidget.el does not, so `M-x' genuinely cannot see `xwidget-webkit-insert-string'
;;; until something loads that file. (Verified: the symbol is not even fbound in
;;; a fresh Emacs, and it is absent from loaddefs.) Declare the two useful ones.
(autoload 'xwidget-webkit-insert-string "xwidget"
  "Insert string into the active field in the current webkit widget." t)
(autoload 'xwidget-webkit-edit-mode "xwidget"
  "Minor mode for editing the content of WebKit buffers." t)

;;; `i' to type, as everywhere else in evil. This deliberately uses the
;;; minibuffer prompt rather than `xwidget-webkit-edit-mode': evil's state maps
;;; live in `emulation-mode-map-alists', which outranks `minor-mode-map-alist',
;;; so edit-mode's remapped self-insert keys stay shadowed by evil normal state
;;; and typing still would not reach the page.
(after! xwidget
  (map! :map xwidget-webkit-mode-map
        :n "i" #'xwidget-webkit-insert-string))
