;; -*- lexical-binding: t; -*-
;; Custom shit (whatever that is) {{{
;; This needs to be first, or the load-theme command won't shut up

(custom-set-faces
 ;; custom-set-faces was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 )

(custom-set-variables
 ;; custom-set-variables was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 '(package-selected-packages
   '(catgirl-theme emacs-snippets git-gutter git-modes highlight-indent-guides magit nyaatree))
 '(package-vc-selected-packages
   '((nyaatree :url "https://codeberg.org/LunarWatcher/emacs-nyaatree.git")
     (emacs-snippets :url "https://codeberg.org/LunarWatcher/emacs-snippets.git")
     (catgirl-theme :url "https://codeberg.org/LunarWatcher/catgirl.el.git"))))
;; }}}
;; Initialise packages {{{
(require 'package)
(add-to-list 'package-archives
             '("melpa" . "https://melpa.org/packages/"))
(package-initialize)
(unless package-archive-contents
  (package-refresh-contents))

;; }}}
(defvar livi-project-dir)
;; Install packages {{{
(use-package emacs
  :custom
  (require-final-newline t)
)

(use-package goto-chg
  :ensure t)

(use-package evil
  :ensure t
  :hook
  ('prog-mode . #'hs-minor-mode)
  :init
  (setq evil-want-keybinding nil)
  (setq evil-want-integration t)
  ;; Not sure why this needs to be run before evil mode is started, but whatever
  (setq select-enable-clipboard nil)
  (setq kill-whole-line 1)
  (setq evil-ex-search-vim-style-regexp t)

  :config
  (evil-mode)
  (evil-set-undo-system 'undo-redo)

  (evil-select-search-module 'evil-search-module 'evil-search)

  (defun livi-adaptive-cr()
    (interactive)
    (cond
     ((string= major-mode "org-mode")               (org-return-and-maybe-indent))
     ;; Something is deeply wrong with the ts-mode implementation of default-indent-new-line that causes it to close and
     ;; immediately start a new comment block, so need to override it here.
     ;; JS mode, though slightly fucky, does not exhibit the same problematic behaviour. I suspect that's just the
     ;; semi-dumb indent function needing a better implementation. ts-mode, however, likely uses a non-standard command,
     ;; and I can't be bothered finding it right now.
     ;; TODO: does this affect tsx-ts-mode too?
     ((string= major-mode "typescript-mode")        (newline 1 "\n"))
     ;; if in a comment in a non-exception language, indent and continue comment
     ((save-excursion (comment-beginning))          (default-indent-new-line))
     ;; default
     (t                                             (newline 1 "\n"))
    )
  )

  (evil-define-key 'normal 'global (kbd "g o") 'ff-find-other-file)
  ;; Replacement for :b#, which infuriatingly hasn't been added. evil-ex-define-command doesn't seem to work here, so
  ;; mapping gy. This was initially bt (consistent with gt), but I fucking forgot about the b motion, so respeced into
  ;; g as the root. Considered using <leader>, but this felt really fucking bad
  (evil-define-key 'normal 'global (kbd "g y") #'evil-switch-to-windows-last-buffer)
  ;; Alternate ctrl-page{up,down}, because maybe it makes more sense to do it this way. Also more consisteny with hjkl,
  ;; which I really should use more
  (evil-define-key 'normal 'global (kbd "g l") #'next-buffer)
  (evil-define-key 'normal 'global (kbd "g h") #'previous-buffer)
  ;; we have \zx at home (also bt alternate with bb<cr>)
  (evil-define-key 'normal 'global (kbd "g b") #'switch-to-buffer)

  (evil-define-key 'insert 'global (kbd "RET") #'livi-adaptive-cr)

  ;; knew I hadn't completely lost it, this is non-standard and I did set it like 7 years ago without remembering:
  ;; https://github.com/LunarWatcher/dotfiles/blob/a4592caf36ed4708d75769242ca29fcd9ee2b6b5/.vimrc#L849
  (setq evil-vsplit-window-right t)
)
;; I forgot I installed this in my vim setup and never realised the ability to jump between if clauses was a plugin
;; It's a really nice feature though :3
(use-package evil-matchit
  :ensure t
  :config
  (global-evil-matchit-mode 1)
)
(use-package evil-surround
  :ensure t
  :config
  (global-evil-surround-mode)
)
;; Again a good idea, but dogshit execution
;; The keybinds make no sense; they're designed to be more vim-inspired, but many of the mode maps forget that the
;; builtin maps often make sense, especially when the mode in question is a menu or a file tree or similar. Why
;; _shouldn't_ enter open a folder, or a file, or an xref entry? 
;; (use-package evil-collection
;;   :ensure t
;;   :init
;;   (setq evil-collection-key-blacklist '("C-y" "C-m"))
;;   :config
;;   (setq evil-collection-mode-list (delq 'xref evil-collection-mode-list))
;;   (evil-collection-init)
;; )
(use-package evil-commentary
  :ensure t
  :config
  (evil-commentary-mode)
)
(use-package evil-numbers
  :ensure t
  :config
  (global-set-key (kbd "C-a") 'evil-numbers/inc-at-pt)
  ;; C-x is so heavily used my emacs that it can't really be mapped. C-S-a is a decent substitute
  (global-set-key (kbd "C-S-a") 'evil-numbers/dec-at-pt)
)

(use-package vertico
  :ensure t
  :init
  (vertico-mode)
  :bind (
    :map vertico-map
         ("<escape>" . abort-recursive-edit)
  )
)

(use-package marginalia
  :ensure t
  :init
  (marginalia-mode))

(use-package consult
  :ensure t
)

;; Note to self: do not install helm. It's fast, but it hijacks everything and works awfully with evil mode
(use-package affe
  :ensure t
  :config
  (defun livi-grep()
    "affe-grep with hidden files excluded and cwd forced to git root if available"
    (interactive)
    (let (
      (affe-grep-command "rg --glob \"!.git\" --hidden --null --color=never --max-columns=1000 --no-heading --line-number -v ^$")
      (default-directory (cond
                          ((boundp 'livi-project-dir)   livi-project-dir)
                          (t                            default-directory))
      )
    )
      (affe-grep)
    )
  )
  (defun livi-grep-nogitignore()
    "affe-grep with hidden files excluded and cwd forced to git root if available"
    (interactive)
    (let (
      (affe-grep-command "rg --glob \"!.git\" --hidden --null --color=never --max-columns=1000 --no-heading --line-number --no-ignore-vcs -v ^$")
      (default-directory (cond
                          ((boundp 'livi-project-dir)   livi-project-dir)
                          (t                            default-directory))
      )
    )
      (affe-grep)
    )
  )

  (defun livi-find()
    "affe-find with hidden files excluded and cwd forced to git root if available"
    (interactive)
    (let (
      (affe-find-command "rg --glob \"!.git\" --hidden --color=never --files")
      (default-directory (cond
                          ((boundp 'livi-project-dir)   livi-project-dir)
                          (t                            default-directory))
      )
    )
      (affe-find)
    )
  )
  (defun livi-find-nogitignore()
    "affe-find with hidden files excluded and cwd forced to git root if available"
    (interactive)
    (let (
      (affe-find-command "rg --glob \"!.git\" --hidden --color=never --files --no-ignore-vcs")
      (default-directory (cond
                          ((boundp 'livi-project-dir)   livi-project-dir)
                          (t                            default-directory))
      )
    )
      (affe-find)
    )
  )

  (setq affe-find-command "rg --glob \"!.git\" --hidden --color=never --files")
  (setq affe-grep-command "rg --glob \"!.git\" --hidden --null --color=never --max-columns=1000 --no-heading --line-number -v ^$")
  (setq affe-count 1000)

  ;; Not a huge fan of how most emacs fuzzy finders use spaces to separate tokens, but affe at least uses spaces and not #, which is
  ;; marginally better. I think this is as close to fzf as I get
  (evil-define-key 'normal 'global (kbd "\\ z x") #'livi-find)
  (evil-define-key 'normal 'global (kbd "\\ z X") #'livi-find-nogitignore)

  (evil-define-key 'normal 'global (kbd "\\ z c") #'livi-grep)
  (evil-define-key 'normal 'global (kbd "\\ z C") #'livi-grep-nogitignore)
)

(use-package elec-pair
  :config
  (electric-pair-mode) ;; enable electric-pair by default

  ;; TODO: having used this for a while, it can certainly be useful, but the defaults for it are far too aggressive to
  ;; be usable. Maybe there's an advice that could make it less rabid?
  (setq electric-pair-delete-adjacent-pairs nil)
  ;; FAR too aggressive, and makes it impossible to insert particularly strings without first inserting a bogus
  ;; character to make electric-pair-mode happy. I don't think this is salvageable. It's also not something I ever need.
  (setq electric-pair-skip-whitespace nil)
)

(use-package savehist
  :ensure t
  :init
  (savehist-mode))

(use-package breadcrumb
  :ensure t
  :config
  (breadcrumb-mode)
)

;; TODO: this is getting ridiculous
(use-package cmake-mode
  :ensure t
  :config
  (add-hook 'cmake-mode-hook
            (lambda()
              (livi-indent-width 4)
              ))
)
(use-package typescript-mode
  :ensure t)
(use-package lua-mode
  :ensure t)
(use-package yaml-mode
  :ensure t)
(use-package json-mode
  :ensure t)
(use-package kotlin-mode
  :ensure t)
(use-package rust-mode
  :ensure t)
(use-package markdown-mode
  :ensure t)
(use-package image-mode
  :config
  ;; I have mixed feelings about this. image-mode makes it easier to preview svgs, since emacs apparently can render
  ;; them, which is great since svg as a format is much easier to write by hand than I remembered, but this also means
  ;; svgs open in image-mode _by default_, rather than in nxml-mode goverened by image-mode. image-mode provides C-c C-c
  ;; to toggle between image and nxml-mode, but if nxml-mode is the default, this is not present. I want the keybind to
  ;; be available, but I don't want the image preview to be the default.
  ;; There's probably a config option for it (maybe?), but haven't bothered checking. This is already an improvement
  ;; over raw fundamental mode, and switching to nxml-mode is still trivial
  (add-to-list `auto-mode-alist '("\\.svg\\'" . image-mode))
)
(use-package nxml-mode
  :config
  (add-to-list `auto-mode-alist '("\\.atom\\'" . nxml-mode))
  (add-to-list `auto-mode-alist '("\\.rss\\'" . nxml-mode))
)
(use-package web-mode
  :ensure t
  :config
  (add-to-list 'auto-mode-alist '("\\.erb\\'" . web-mode))
  (add-to-list 'auto-mode-alist '("\\.mustache\\'" . web-mode))
  (add-to-list 'auto-mode-alist '("\\.iris\\'" . web-mode))
  (setq web-mode-engines-alist
        '(
          ("jinja"    . "\\.iris\\'")
        )
  )
  (setq web-mode-enable-front-matter-block t)

  ;; web-mode interferes with electric-pairs, and results in {{<space> -> {{ }}}}, which is just
  ;; infuriating. auto-closing deals with html tags, and it's also pretty shit. Need to find a better plugin to deal
  ;; with HTML tags.
  (setq web-mode-enable-auto-closing nil)
  (setq web-mode-enable-auto-pairing nil)
)

(use-package project
  :ensure t
  :config
)

(use-package eglot
  :ensure t
  :init
  (setq read-process-output-max (* 1024 1024))
  ;; I do not understand emacs.
  ;; LSP perf guides say to use a high gc-cons-threshold to avoid
  ;; problems. https://emacs.stackexchange.com/questions/5351/optimizing-font-lock-performance#comment46173_9964 says
  ;; this is a problem because shit piles up
  ;; (setq gc-cons-threshold 100000000)

  ;; kill logging (appears to be very slow, especially with typescript's sloppily built LSP).
  ;; Not sure if this actually needs to be in :init, but it's used to create eglot-events-buffer-config which is set on
  ;; load, so I assume it needs to be in :init
  (setq eglot-events-buffer-size 0)
  :config
  (add-hook 'c++-mode-hook 'eglot-ensure)
  (add-hook 'c-mode-hook 'eglot-ensure)
  (add-hook 'lua-mode-hook 'eglot-ensure)
  (add-hook 'javascript-mode-hook 'eglot-ensure)
  (add-hook 'typescript-mode-hook 'eglot-ensure)
  (add-hook 'python-mode-hook 'eglot-ensure)

  (evil-define-key 'normal 'global (kbd "M-q") #'eglot-code-actions)

  (add-to-list
   'eglot-server-programs
   `((c-mode c++-mode c++-ts-mode c-ts-mode)
     "clangd"
     "--background-index=true"
     "--compile-commands-dir=build"
     "--header-insertion=iwyu"
     ;; https://github.com/clangd/clangd/issues/1262
     ;; (did fuckall)
     ;; "--query-driver=/usr/bin/gcc,/usr/bin/g++"
     )
   )

  (add-to-list
   'eglot-server-programs
   `(lua-mode "luals")
   )

  (add-to-list
   'eglot-server-programs
   `(python-mode "ty")
   )
  (add-to-list
   'eglot-server-programs
   `(kotlin-mode "intellij-server" "--stdio")
   )

  (add-to-list
   'eglot-server-programs
   `((typescript-mode js-mode js-jsx-mode tsx-ts-mode)
     . ,(eglot-alternatives
       `(
         ("typescript-language-server" "--stdio")
         )
       )
     )
   )

  (setq project-vc-extra-root-markers
        '(
          ".venv/"
          "pyproject.toml"
          "requirements.txt"
          "CMakeLists.txt"
          "settings.gradle.kts"
          "pnpm-lock.yaml"
          ))


  ;; At least clangd does not provide an acceptable indentexpr. it completely fucks up C indent, and handles arguments
  ;; weirdly in C++. Looks like ty might be getting screwed over too?
  (setopt eglot-ignored-server-capabilities (list :documentOnTypeFormattingProvider))
  (defun find-lsp()
    (interactive)
    (evil-echo "%s" (process-command (jsonrpc--process (eglot-current-server))))
  )
  ;; not really useful
  (setq eglot-code-action-indications nil)
  (add-hook 'eglot-managed-mode-hook
            (lambda ()
              (setq eldoc-documentation-functions
                             '(flymake-eldoc-function
                               eglot-signature-eldoc-function
                               eglot-hover-eldoc-function)))
            )
  (setq eldoc-echo-area-use-multiline-p 10)

  (evil-define-key 'normal 'global (kbd "g d") 'xref-find-definitions)
  (evil-define-key 'normal 'global (kbd "g r") 'xref-find-references)
  )

(use-package eldoc
  :config
  (evil-define-key 'normal 'global (kbd "K") #'eldoc)
)

(use-package flymake
  :ensure t
  :config
  (flymake-mode t)
  ;; Virtual text diagnostics
  ;; Would massively prefer under the current line, but that doesn't appear to be an option :(
  ;; There's a plugin that does it (flyover)), but it has all the signs of AI slop.
  ;; pretty neat that the core functionality is built-in though. `sideline' has something equivalent,
  ;; which I nearly used until I found that there were built-ins for it
  ;; need to add some styling to it I think, I might be able to sneak in icons or something in one of the faces.
  ;; Edit: never mind, it makes emacs completely shit itself if the diagnostics list is long
  (setq flymake-show-diagnostics-at-end-of-line nil)
)
;; (use-package treesit-auto
;;   :ensure t
;;   :config
;;   (global-treesit-auto-mode)
;; )
(use-package rainbow-mode
  :ensure t)

(use-package markdown-ts-mode)
(use-package treesit
  :config
  (add-to-list 'auto-mode-alist '("\\.yaml\\'" . yaml-ts-mode))
  ;; According to an mail list thread, js-ts-mode includes jsx support
  ;; tsx/jsx seems to be a clusterfuck in terms of support though. js-jsx-mode doesn't seem to work well with
  ;; autocomplete.
  ;; Arch is still on 30.x unfortunately.
  ;; For context, 31.x seems to add proper auto-install of the ts modes. On my mint work machine where I built
  ;; emacs from source,tsx-ts-mode just works. On my personal arch machine, this would require a lot of extra
  ;; setup. I do, however, not voluntarily use react et. al because they're ass and consume the resources of like
  ;; hundreds of instances of my own webserver while idling, so I don't care.
  ;; I only use this at work and for testing. Losing yaml-ts-mode is more annoying, because it at least makes the
  ;; highlights decent. The yaml defs by default are wonky.
  (add-to-list 'auto-mode-alist '("\\.jsx\\'" . js-ts-mode))
  (add-to-list 'auto-mode-alist '("\\.tsx\\'" . tsx-ts-mode))
  (add-to-list 'auto-mode-alist '("\\.md\\'" . markdown-ts-mode))

  (setq treesit-auto-install-grammar 'always)
  )

;; I like the principle behind corfu, but it has several severe issues. Notably, it ends up going under the scrollbar,
;; and when completing, it ends up causing scroll and then subsequently breaking its own display if the resulting match
;; is long enough that scroll happens. This seems to have been made much worse by emacs 31 (maybe 30, I skipped from 29
;; to 31 due to debian's stable packaging crap)
;; (use-package corfu
;;   :ensure t
;;   :custom
;;   (corfu-auto t)
;;   ;; I don't entirely understand what this does, but this half seems to be required to be able to select the first entry?
;;   ;; I still now need ctrl-n ctrl-y to select the first result. I can probably just add a key that does c-n c-y
;;   (corfu-preselect 'prompt)
;;   :config
;;   (global-corfu-mode)
;;   (corfu-popupinfo-mode)

;;   (define-key corfu-map (kbd "RET") nil)
;;   (global-set-key (kbd "C-SPC") #'completion-at-point)
;;   (evil-define-key 'insert 'global (kbd "C-y") #'corfu-insert)
;;   ;; ispell-word-completion does not work for whatever reason. It requires /usr/share/dict/words, which only works with
;;   ;; english, so the popup is useless
;;   (setq text-mode-ispell-word-completion nil)
;; )

(defun livi-company-abort()
  "Used to allow <esc> in company mode to both abort company and switch to normal mode"
  (interactive)
  (company-abort)
  (evil-normal-state)
)
(use-package company
  :ensure t
  :bind(
    :map company-active-map
         ("<return>" . nil)
         ("RET" . nil)
         ("<escape>" . #'livi-company-abort)
         ("C-y" . #'company-complete-selection)
         ("C-q" . #'company-abort)
  )
  :config
  (global-company-mode)

  (global-set-key (kbd "C-SPC") #'company-complete)

  ;; doesn't really go here but whatever; config for the builtin completions buffer, that takes over parts of what corfu
  ;; used to do (notably tempel completions)
  (setq completion-eager-update t)
  (setq completion-eager-display 'auto)
  ;; M-up is inoperable while the keys that trigger the command are on C-t, so it's a lot of modifier switching and I
  ;; get confused
  (setq minibuffer-visible-completions 'up-down)

  (evil-declare-change-repeat 'company-complete)
)

(use-package cape
  :ensure t
  :bind (
       ("C-c C-f" . cape-file)
  )
  :config
  (advice-add 'eglot-completion-at-point :around #'cape-wrap-buster)
  (advice-add 'eglot-completion-at-point :around #'cape-wrap-noninterruptible)
)

;; (use-package eldoc-box
;;   :ensure t
;;   :hook (eldoc-mode . eldoc-box-hover-at-point-mode))

(use-package nerd-icons
  :ensure t
)
(use-package nyaatree
  ;; TODO: emacs' builtin speedbar appears to be fairly capable now and amy replace nyaatree at some point, but failed
  ;; to configure it on the first go:
  ;; * It's not a window, so can't navigate to it in the same way
  ;; * evil-collection _really_ fucks up the keybinds; evil-collection needs to be disabled on speedbar and the keybinds
  ;;   rebuilt from scratch with sane standards
  ;; * I suspect it'll struggle a lot with the root, which may eliminate it entirely even if it is otherwise suitable;
  ;; if the root always foolows the vc root, it will not work regardless. I have not attempted to verify this at this
  ;; time, because I cannot be bothered.
  :vc (:url "https://codeberg.org/LunarWatcher/emacs-nyaatree.git"
            :rev :newest)
  :ensure t
  ;; :load-path "/home/olivia/programming/emacs/emacs-nyaatree/"
  :config
  (setq nyaatree-theme (if (display-graphic-p) 'nerd-icons 'arrow))
  (setq nyaatree-show-hidden-files t)
  (setq nyaatree-confirm-create-file 'off-p)
  (setq nyaatree-confirm-create-directory 'off-p)
  (setq nyaatree-confirm-delete-file 'y-or-n-p)
  (setq nyaatree-confirm-delete-directory-recursively 'y-or-n-p)
  (setq nyaatree-confirm-kill-buffers-for-files-in-directory 'off-p)
  (setq nyaatree-window-fixed-size nil)

  (setq nyaatree-show-hidden-files t)
  (setq nyaatree-theme 'nerd-icons)

  (global-set-key [f2] 'nyaatree-toggle)
  (define-key nyaatree-mode-map (kbd "<return>") #'nyaatree-enter)

  (add-hook
    'nyaatree-mode-hook
    (lambda()
      (evil-define-key 'normal 'local (kbd "v") #'nyaatree-enter-horizontal-split)
      (evil-define-key 'normal 'local (kbd "s") #'nyaatree-enter-vertical-split)
      (evil-define-key 'normal 'local (kbd "<f5>") #'nyaatree-refresh)
      ; Need to port the keybinds that usually come from evil-collection after the fork
      (evil-define-key 'normal 'local (kbd "dd") #'nyaatree-delete-node)
    )
  )

  (evil-define-key 'normal 'global (kbd "\\ f s") #'nyaatree-find)
)

(use-package catgirl-theme
  :vc (:url "https://codeberg.org/LunarWatcher/catgirl.el.git"
            :rev :newest)
  :ensure t
  :config
  (load-theme 'catgirl :no-confirm)
)
;; (load-file "/home/olivia/programming/emacs/catgirl.el/catgirl-theme.el")

(use-package org
  :config
  (progn (org-remove-from-invisibility-spec '(org-link))
         (org-restart-font-lock)
         (setq org-descriptive-links nil)
         (setq org-adapt-indentation t)
  )
)

;; Upstream doom-modeline is AI slop now.
;; (use-package doom-modeline
;;   :ensure t
;;   :config
;;   (doom-modeline-mode 1)
;;   ;; Not sure what half of this does; pretty sure it's all the defaults.
;;   (setq doom-modeline-icon t)
;;   (setq doom-modeline-major-mode-icon t)
;;   (setq doom-modeline-major-mode-color-icon t)
;;   (setq doom-modeline-buffer-state-icon t)
;;   (setq doom-modeline-buffer-modification-icon t)
;;   (setq doom-modeline-buffer-name t)
;;   (setq doom-modeline-lsp-icon t)
;;   (setq doom-modeline-percent-position '(-3 "%p"))
;;   (setq doom-modeline-position-column-format '("C%c"))
;;   (setq doom-modeline-enable-buffer-position t)

;;   (setq doom-modeline-total-line-number t)

;;   (setq doom-modeline-modal-icon t)
;;   (setq doom-modeline-enable-word-count t)
;;   (setq doom-modeline-continuous-word-count-modes '(markdown-mode text-mode))
;; )

;; 2026-08-14: AI slop appears to be banned: https://github.com/magit/magit/pull/5458
(use-package magit
  :ensure t
  :demand t
  :bind (
    :map magit-blame-read-only-mode-map
         ("b" . magit-blame-addition)
  )
  :init
  (evil-ex-define-cmd "blame" #'magit-blame-addition)
  (evil-ex-define-cmd "commit" #'magit-blame-commit)
  :config
  ;; TODO: do these need to be :config, or can they be merged into :init? I just cannot understand the difference
  (evil-make-overriding-map magit-blame-read-only-mode-map 'normal)

  ;; https://github.com/noctuid/evil-guide#why-dont-keys-defined-with-evil-define-key-work-immediately
  (add-hook 'magit-blame-read-only-mode-hook #'evil-normalize-keymaps)
)

(use-package git-modes
  :ensure t)
;; TODO: consider replacing or forking, upstream is archived: https://github.com/emacsorphanage/git-gutter
(use-package git-gutter
  :ensure t
  :config
  (global-git-gutter-mode)
)

(use-package highlight-indent-guides
  :ensure t
  :config
  (setq highlight-indent-guides-method 'character)
)

(use-package tempel
  :ensure t
  :config

  (evil-define-key 'insert 'global (kbd "C-t") #'tempel-complete)
)

(use-package emacs-snippets
  :vc (:url "https://codeberg.org/LunarWatcher/emacs-snippets.git"
            :rev :newest)
  :ensure t
)
;; (load-file "/home/olivia/programming/emacs/emacs-snippets/emacs-snippets.el")
(use-package editorconfig
  :config
  (editorconfig-mode)
  )

(use-package xref
  :config
  ;; Unfuck functionality that evil-mode takes away
  (add-hook 'xref--xref-buffer-mode-hook
    (lambda()
        (evil-define-key 'normal 'local (kbd "e") #'xref-change-to-xref-edit-mode)
        (evil-define-key 'normal 'local (kbd "RET") #'xref-goto-xref)
    ))
  )

;; }}}
;; Configure emacs standards {{{
;; (setq warning-minimum-level :error) ;; prevent emacs from whining about evil
(set-frame-font "SauceCodePro Nerd Font 11" nil t)
;; Sigh
(set-face-font 'fixed-pitch "SauceCodePro Nerd Font 11")
(set-face-font 'fixed-pitch-serif "SauceCodePro Nerd Font 11")

(setq display-line-numbers-grow-only t) ; Prevent shrinking when the number of lines decreases
(setq display-line-numbers-width-start t) ; Keep the column count fixed

(global-display-line-numbers-mode 1) ;; set number
(global-hl-line-mode 1) ;; set cursorline

;; Hide startup shit
(setq inhibit-startup-screen t)
(setq initial-scratch-message nil)

(setq-default indent-tabs-mode nil) ; use tabs instead of spaces
(setq-default tab-always-indent nil)
(setq-default tab-width 4)
(setq-default indent-line-function 'insert-tab)
;; I am no longer fucking asking
(global-set-key (kbd "TAB") 'tab-to-tab-stop)

(setq cmake-tab-width 4)
(setq lua-indent-level 4)

(setq-default whitespace-style '(face tab-mark newline-mark trailing))
(setq-default whitespace-display-mappings
      '(
        ;; carriage return (Windows) -> ¶ else #
        (newline-mark ?\r [182] [35])
        ;; tabs -> » else >
        (tab-mark ?\t [187 ?\t] [62 ?\t])
        )
      )

(global-whitespace-mode 1)
(setq nobreak-char-display t)
(set-char-table-range glyphless-char-display
                      (char-from-name "ZERO WIDTH SPACE") 'hex-code)
(set-char-table-range glyphless-char-display
                      (char-from-name "ZERO WIDTH NO-BREAK SPACE") 'hex-code)
;; }}}
;; Disable built-in toolbar
(tool-bar-mode -1)
;; Not entirely ready to use this yet.
;; (menu-bar-mode -1)

;; Tab bar
;; (tab-bar-mode) ; Proper tabs
(setq tab-bar-tab-hints t) ; proper tabs get numbered
(setq tab-bar-show 1)
(setq tab-bar-separator "│")

(global-tab-line-mode) ; Buffer tabs
(setq tab-line-separator "│")

(defun livi-indent-width(size)
  "Utility for setting the indent width.
This function wraps all the portable options for standard emacs and evil mode,
and additionally sets the indent spec for every single language I use.
This will likely waste a few bytes of RAM per buffer, but it makes
my life a lot easier.

This function could be avoided if there just was a single fucking setting for
defining the indent width rather than like 8001"
  (setq-local tab-width size)
  (setq-local evil-shift-width size)

  (setq-local c-basic-offset size)
  (setq-local c-indent-level size)
  (setq-local c-ts-indent-offset size)
  (setq-local cmake-tab-width size)
  (setq-local js-indent-level size)
  (setq-local lua-indent-level size)
  (setq-local python-indent-offset size)
  (setq-local typescript-indent-level size)
  (setq-local yaml-indent-offset size)
)

;; C mode {{{
(defun livi-c-mode-hook()
  (livi-indent-width 4)
  ;; https://www.gnu.org/software/emacs//manual/html_node/efaq/Customizing-C-and-C_002b_002b-indentation.html
  (c-set-offset 'substatement-open 0)
  (c-set-offset 'innamespace 0)
  (c-set-offset 'arglist-intro '+)
  (c-set-offset 'arglist-close 0)
  (c-set-offset 'arglist-cont-nonempty '+)

  ;; Fucking why
  ;; https://emacs.stackexchange.com/a/19316
  (setq c-ignore-auto-fill '(string))

  (add-to-list 'c-offsets-alist '(arglist-close . c-lineup-close-paren))
  (setq c-tab-always-indent nil)

  (local-set-key (kbd "TAB") 'tab-to-tab-stop)
)

(add-hook 'c-mode-common-hook 'livi-c-mode-hook)
;; }}}
;; YAML mode {{{
(defun livi-yaml-mode-hook()
  (livi-indent-width 2)
  ;; Yaml counts as text, which disables all the nice features
  (livi-code-mode)
)
(add-hook 'yaml-ts-mode-hook 'livi-yaml-mode-hook)
;; }}}
;; Python mode
(add-hook
 'python-mode-hook
 (lambda()
   (setq-local fill-column 79) ; per pep-whatever
   (livi-indent-width 4)
 )
)
;; JS/TS
(add-hook
 'js-mode-hook
 (lambda()
   (livi-indent-width 2)
 )
)
(add-hook
 'typescript-mode-hook
 (lambda()
   (livi-indent-width 2)
 )
)

;; Standards
(setq-default fill-column 120)
;; Required to display fill-column
(global-display-fill-column-indicator-mode)

(defun livi-code-mode()
  "Pseudo-mode used for things used in code, to allow for use in filetypes that don't count as code."
  (visual-line-mode -1)
  (auto-fill-mode 1)
  (toggle-truncate-lines 1)
  (electric-indent-local-mode 1)
  (setq evil-auto-indent 1)
  (highlight-indent-guides-mode 1)
)
;; disable soft wrap in code
(add-hook 'prog-mode-hook 'livi-code-mode)
;; enable word wrap in text files
(add-hook 'text-mode-hook (lambda ()
  (visual-line-mode 1)
  (auto-fill-mode -1)
  (setq fill-column 999999999)
  (display-fill-column-indicator-mode -1)

  ;; Prevents indented paragraph continuations on hard wrap
  (setq adaptive-fill-mode nil
        fill-prefix "")

  ;; required to get indents to fuck off
  (electric-indent-local-mode -1)
  (setq evil-auto-indent nil)
  ;; Doesn't work, relies on /usr/share/dict/words (what the fuck is the point of aspell if nothing uses it??)
  ;; (add-to-list 'completion-at-point-functions #'cape-dict)
))

(add-hook
  'git-commit-mode-hook
  (lambda()

    (visual-line-mode -1)
    (auto-fill-mode 1)
    ;; the first line is at 50, but can't have two wrap points
    (setq fill-column 72)

    (display-fill-column-indicator-mode 1)
  )
)

;; Dump autofiles elsewhere
(setf make-backup-files nil)
(setq auto-save-file-name-transforms
  `((".*" "~/.emacs-saves/" t)))
(setq lock-file-name-transforms
   '(("\\`/.*/\\([^/]+\\)\\'" "/tmp/\\1" t)))

;; disable scroll acceleration
(setq-default mouse-wheel-scroll-amount '(0.07))
(setq-default mouse-wheel-progressive-speed nil)

;; no jumping on scroll
(setq scroll-step 1)
;; scrolloff
(setq scroll-margin 5)

;; Stop asking whether or not to follow symlinks
(setq vc-follow-symlinks t)

;; Misc. minor modes
(column-number-mode)

(defun livi-expand-c-comment-block(orig-fun &rest args)
  "Conditionally expands C syle comment blocks.
If the next line contains a *, the expansion is skipped. Otherwise, /* and /** are
expanded into a full
```cpp
/**
 *
 */
```
form. The continuation of such comments is managed by an insert override of <CR> in the evil mode :config block"
  (let* ((first-comment-line (looking-back "/\\*\\*?\\s-*.*"))
         (next-line (looking-at "\\s-*\n.*\\*"))
         (star-col-num (when (and first-comment-line (not next-line))
                         (save-excursion
                           (re-search-backward "/\\*")
                           (1+ (current-column))))))
    (apply orig-fun args)
    (when (and first-comment-line (not next-line))
      (save-excursion
        (newline)
        (dotimes (cnt star-col-num)
          (insert " "))
        (move-to-column star-col-num)
        (insert "*/"))
      (move-to-column star-col-num)
      (insert "*")
     ))
  (when (not (looking-back " "))
    (insert " ")))
(advice-add 'c-indent-new-comment-line :around #'livi-expand-c-comment-block)

;; Utilities
(defun yaml2json()
  "yaml2json (ugly print). For pretty print, use yaml2jsonp"
  (interactive)
  (livi-internal-yaml2jsonp nil)
)
(defun yaml2jsonp()
  "yaml2json (pretty print). Converts to JSON with an indent of 4. For other indents, reindent retroactively"
  (interactive)
  (livi-internal-yaml2jsonp 4)
)
(defun livi-internal-yaml2jsonp(indent)
  (let ((beg (point-min))
        (end (point-max)))
    (when (and (evil-visual-state-p) evil-visual-beginning evil-visual-end)
      (setq beg evil-visual-beginning
            end evil-visual-end))
    (when (and (use-region-p) (not (evil-visual-state-p)))
      (setq beg (region-beginning)
            end (region-end)))
    ;; This is not the best solution, but yq is AI slop
    (shell-command-on-region beg end
                             (concat
                              "python3 -c 'import sys, yaml, json; print(json.dumps(yaml.safe_load(sys.stdin), "
                              (when (integerp indent)
                                (format "indent=%d" indent)
                              )
                              "))'"
                             )
                             t
                             "*yaml2json-output*"
                             nil
                             t)
  )
)

(defun ccd(dir)
  "Custom cd function for sane project management.
This function:
* Invokes `cd'
* Invokes `nyaatree-dir'
* Sets livi-project-dir
)"
  (interactive
   (list
    (minibuffer-with-setup-hook
        (lambda ()
          (setq-local minibuffer-completion-table
		      (apply-partially #'locate-file-completion-table
				       cd-path nil))
          (setq-local minibuffer-completion-predicate
		      (lambda (dir)
			(locate-file dir cd-path nil
				     (lambda (f) (and (file-directory-p f) 'dir-ok))))))
      (setq cd-path (list "./"))
      (read-directory-name "Change default directory: "
                           default-directory default-directory
                           t))))

  (setq cd-path (list "./"))
  (setq livi-project-dir
   (or
    (and (file-remote-p (expand-file-name dir))
         (file-accessible-directory-p (expand-file-name dir))
         (expand-file-name dir))
    (locate-file dir cd-path nil
                 (lambda (f) (and (file-directory-p f) 'dir-ok)))
   )
  )

  (cd-absolute livi-project-dir)
  (nyaatree-dir livi-project-dir)
)

(defun reload()
  "Utility command for reloading the config file"
  (interactive)
  (load-file "~/.emacs")
)

(evil-define-command livi-evil-shiftwidth(width)
  "Utility command for setting the shiftwidth.
You should use `:shiftwidth 1234' rather than calling this function directly."
  (interactive "<a>")
  (let (
        (target-indent (cl-parse-integer width))
  )
    (livi-indent-width target-indent)
    )
  )

(evil-ex-define-cmd "shiftwidth" #'livi-evil-shiftwidth)
(evil-ex-define-cmd "W" #'evil-write)

;; TODO: consider tweaking values. 5 feels fine, but maybe a bit weird?
(defun livi-scroll-right() (interactive) (scroll-right 5))
(defun livi-scroll-left() (interactive) (scroll-left 5))

(bind-key (kbd "C-<prior>")         #'previous-buffer) ;; PageUp
(bind-key (kbd "C-<next>")          #'next-buffer) ;; PageDown

;; Enable scroll-left (disabled by default because it's "confusing", though I think this is mostly just because the
;; keybind for it is utter dogshit)
(put 'scroll-left 'disabled nil)
(bind-key (kbd "S-<wheel-up>")      #'livi-scroll-right)
(bind-key (kbd "S-<wheel-down>")    #'livi-scroll-left)

(defun livi-update()
  (interactive)
  ;; required for package-upgrade-all to work properly, because package-upgrade-all can some
  ;; times end up being stale, and result in upgrade errors
  (package-refresh-contents)
  (package-upgrade-all)
  (package-vc-upgrade-all)
)
