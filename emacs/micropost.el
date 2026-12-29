;;; micropost.el --- MicroPost dynamic module and inline math previews -*- lexical-binding: t; -*-

;; Author: Kyle Andrews <kyle.c.andrews@gmail.com>
;; Maintainer: Kyle Andrews <kyle.c.andrews@gmail.com>
;; URL: https://github.com/wdkrnls/micropost
;; Version: 0.1.0
;; Package-Requires: ((emacs "29.1"))
;; Keywords: tex, tools, convenience
;; SPDX-License-Identifier: GPL-3.0-or-later

;; This file is not part of GNU Emacs.

;; This file is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation; either version 3, or (at your option)
;; any later version.

;; This file is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; For a full copy of the GNU General Public License
;; see <https://www.gnu.org/licenses/>.

;;; Commentary:
;; Load the MicroPost dynamic module for rendering MetaPost / MicroTeX
;; vector graphics, plus an optional set of `mp-' buffer preview commands
;; (similar in spirit to math-preview) that render TeX math snippets inline
;; with MicroPost itself.  No Node.js, no TeX Live, no external processes.

;;; Code:

(require 'cl-lib)
(require 'subr-x)

(defgroup micropost nil
  "MetaPost + MicroTeX vector graphics."
  :group 'text)

(defun micropost--default-module ()
  "Return the default base path of the MicroPost dynamic module.
In an installed package or extracted tarball the module and Makefile sit
next to `micropost.el'; in the source checkout the built module lives in
`build/' under the repository root."
  (let* ((file (or load-file-name buffer-file-name default-directory))
         (dir (file-name-directory (expand-file-name file))))
    (cond
     ((file-exists-p (expand-file-name "Makefile" dir))
      (expand-file-name "micropost-module" dir))
     ((file-exists-p (expand-file-name "../Makefile" dir))
      (expand-file-name "build/micropost-module"
                        (expand-file-name ".." dir)))
     (t (expand-file-name "micropost-module" dir)))))

(defcustom micropost-module
  (let ((env (getenv "MICROPOST_MODULE")))
    (if (and env (not (string-empty-p env)))
        env
      (micropost--default-module)))
  "Path base of the MicroPost dynamic module, with or without its suffix.
If the module is missing or older than its source, `micropost-build-command'
is run to build it.  It can also name the full path to an already built
module."
  :type 'file)

(defcustom micropost-build-command "make emacs"
  "Shell command that builds the MicroPost dynamic module.
It is run in the directory containing `Makefile' (or the module's build
directory).  The build output is collected in the `*micropost-build*'
buffer."
  :type 'string)

(defun micropost--module-suffix ()
  "Return the Emacs module suffix for this Emacs build."
  (or module-file-suffix ".so"))

(defun micropost--module-binary ()
  "Return the full path of the compiled MicroPost module."
  (let ((path (expand-file-name micropost-module))
        (suffix (micropost--module-suffix)))
    (if (string-suffix-p suffix path)
        path
      (concat path suffix))))

(defun micropost--module-directory ()
  "Return the directory in which to run the module build command.
Prefer a directory holding the CMake project so a generated Makefile in
a build/ subdirectory is not mistaken for the project Makefile."
  (let ((dir (file-name-directory (micropost--module-binary))))
    (cond
     ((file-exists-p (expand-file-name "CMakeLists.txt" dir)) dir)
     ((file-exists-p (expand-file-name "../CMakeLists.txt" dir))
      (expand-file-name ".." dir))
     ((file-exists-p (expand-file-name "Makefile" dir)) dir)
     (t dir))))

(defun micropost--module-setup-file ()
  "Return the CMakeLists.txt or Makefile used to build the module."
  (let ((dir (micropost--module-directory)))
    (cond
     ((file-exists-p (expand-file-name "CMakeLists.txt" dir))
      (expand-file-name "CMakeLists.txt" dir))
     ((file-exists-p (expand-file-name "Makefile" dir))
      (expand-file-name "Makefile" dir))
     (t nil))))

(defun micropost--module-up-to-date-p ()
  "Return non-nil if the compiled MicroPost module exists and is current."
  (let* ((binary (micropost--module-binary))
         (dir (micropost--module-directory))
         (source (expand-file-name "emacs/micropost-module.c" dir)))
    (and (file-exists-p binary)
         (or (not (file-exists-p source))
             (file-newer-than-file-p binary source)))))

(defun micropost--build-module ()
  "Build the MicroPost dynamic module using `micropost-build-command'."
  (let* ((dir (micropost--module-directory))
         (default-directory (file-name-as-directory dir))
         (buffer (get-buffer-create "*micropost-build*")))
    (unless (file-exists-p (expand-file-name "Makefile" dir))
      (user-error "Cannot build the MicroPost module: no Makefile in %s" dir))
    (with-current-buffer buffer
      (erase-buffer)
      (insert (format "Building the MicroPost module in %s\n\n" dir)))
    (let ((status (call-process shell-file-name nil buffer nil
                                shell-command-switch micropost-build-command)))
      (unless (and (integerp status) (zerop status))
        (display-buffer buffer)
        (user-error "MicroPost module build failed; see buffer %s"
                    (buffer-name buffer))))))

(defun micropost--ensure-module ()
  "Load the MicroPost module, building it first if missing or stale."
  (unless (fboundp 'micropost--module-p)
    (unless (micropost--module-up-to-date-p)
      (message "Building the MicroPost module...")
      (micropost--build-module))
    (module-load (micropost--module-binary))
    (unless (fboundp 'micropost--module-p)
      (user-error "Loaded %s but it did not provide the MicroPost module"
                  (micropost--module-binary)))))

;; These public wrappers load (and if needed build) the module lazily.
;; Once the module is loaded its functions replace these wrappers.

(defun micropost-version ()
  "Return the MicroPost library version."
  (micropost--ensure-module)
  (funcall (symbol-function 'micropost-version)))

(defun micropost-init (&optional res)
  "Initialize MicroPost, optionally from resource directory RES."
  (micropost--ensure-module)
  (funcall (symbol-function 'micropost-init) res))

(defun micropost-shutdown ()
  "Release MicroPost's engines."
  (if (fboundp 'micropost--module-p)
      (funcall (symbol-function 'micropost-shutdown))
    nil))

(defun micropost-render (input kind &optional format size mode display width background)
  "Render INPUT with MicroPost.
KIND is \"tex\", \"mp\" or \"figure\".  FORMAT is \"svg\" (default) or
\"ps\".  SIZE overrides the font size.  MODE is \"math\", \"mixed\" or
\"document\"; DISPLAY selects display style; WIDTH and BACKGROUND are
passed through for TeX rendering."
  (micropost--ensure-module)
  (funcall (symbol-function 'micropost-render)
           input kind format size mode display width background))

;;;###autoload
(defun micropost-render-to-file (input kind file &optional format size)
  "Render INPUT (KIND = \"tex\", \"mp\" or \"figure\") into FILE.
FORMAT is \"svg\" (default) or \"ps\".  SIZE sets the font size.
Returns FILE."
  (let ((data (micropost-render input kind (or format "svg") size)))
    (with-temp-file file
      (set-buffer-multibyte nil)
      (insert data))
    file))

;;;###autoload
(defun micropost-render-to-buffer (input kind &optional format size)
  "Render INPUT and return an SVG/PS string in a temporary buffer."
  (let ((data (micropost-render input kind (or format "svg") size)))
    (with-current-buffer (get-buffer-create "*micropost*")
      (erase-buffer)
      (set-buffer-multibyte nil)
      (insert data)
      (goto-char (point-min))
      (current-buffer))))

;;; ---------------------------------------------------------------------------
;;; Inline TeX previews (mp- prefix)
;;; ---------------------------------------------------------------------------

(defgroup mp nil
  "Inline previews rendered with MicroPost."
  :group 'text
  :prefix "mp-")

(defgroup mp-tex-preview nil
  "Inline TeX math previews rendered with MicroPost."
  :group 'mp
  :prefix "mp-tex-preview-")

(defcustom mp-tex-preview-scale 1.0
  "Default scale for new TeX preview images."
  :type 'number
  :group 'mp-tex-preview)

(defcustom mp-tex-preview-scale-increment 0.1
  "Scale change per `mp-tex-preview-increment-scale' step."
  :type 'number
  :group 'mp-tex-preview)

(defcustom mp-tex-preview-min-scale 0.1
  "Smallest allowed TeX preview scale."
  :type 'number
  :group 'mp-tex-preview)

(defcustom mp-tex-preview-font-size nil
  "MicroTeX font size in pixels for previews.
If nil, use the buffer's default font height when a real frame font is
available, otherwise fall back to 20 (MicroTeX's default)."
  :type '(choice (const :tag "Automatic" nil) number)
  :group 'mp-tex-preview)

(defcustom mp-tex-preview-ascent 'center
  "Image `:ascent' value for previews.
Can be `center' or an integer percentage of the image height."
  :type '(choice (const :tag "Centered" center) integer)
  :group 'mp-tex-preview)

(defcustom mp-tex-preview-margin nil
  "Image `:margin' property for previews (nil for none).
A number means horizontal margin in pixels; a cons cell (LEFT . RIGHT)
sets each side separately."
  :type '(choice (const :tag "None" nil) integer (cons integer integer))
  :group 'mp-tex-preview)

(defcustom mp-tex-preview-foreground nil
  "Foreground colour for preview glyphs.
If nil, use the buffer's default face foreground (theme-aware).
If a colour string such as \"#000000\", use that colour."
  :type '(choice (const :tag "Buffer default" nil) color)
  :group 'mp-tex-preview)

(defcustom mp-tex-preview-background nil
  "Background colour for preview SVGs.
If nil, keep the SVG transparent.  If `auto', use the buffer's default
background colour.  If a colour string, pass it to MicroPost."
  :type '(choice (const :tag "Transparent" nil)
                 (const :tag "Buffer background" auto)
                 color)
  :group 'mp-tex-preview)

(defcustom mp-tex-preview-inline-delimiters
  '(("\\(" . "\\)")
    ("$" . "$"))
  "Alist of (LEFT . RIGHT) delimiters for inline TeX math.
The delimiters are included in the overlay but stripped before rendering."
  :type '(repeat (cons string string))
  :group 'mp-tex-preview)

(defcustom mp-tex-preview-display-delimiters
  '(("\\[" . "\\]")
    ("$$" . "$$"))
  "Alist of (LEFT . RIGHT) delimiters for display TeX math.
The delimiters are included in the overlay but stripped before rendering."
  :type '(repeat (cons string string))
  :group 'mp-tex-preview)

(defcustom mp-tex-preview-inline-environments
  '("math")
  "LaTeX environment names rendered in inline math style."
  :type '(repeat string)
  :group 'mp-tex-preview)

(defcustom mp-tex-preview-display-environments
  '("equation" "equation*"
    "align" "align*" "alignat" "alignat*" "flalign" "flalign*"
    "gather" "gather*" "multline" "multline*"
    "eqnarray" "eqnarray*" "displaymath" "split")
  "LaTeX environment names rendered in display math style.
The whole \\begin{...}...\\end{...} block is replaced by its preview."
  :type '(repeat string)
  :group 'mp-tex-preview)

(defcustom mp-tex-preview-ignore-comments t
  "When non-nil, skip TeX math that starts inside a `%' line comment."
  :type 'boolean
  :group 'mp-tex-preview)

(defcustom mp-svg-overlay-line-file-function nil
  "Function returning an SVG file name for `mp-svg-overlay-line-at-point'.
It is called with no arguments at the current point and should return a
file name string (or nil to fall back to `completing-read').  If this
variable is nil, `mp-svg-overlay-line-at-point' prompts for a file name.
It is intended to be let-bound, for example:
  (let ((mp-svg-overlay-line-file-function (lambda () \"line.svg\")))
    (mp-svg-overlay-line-at-point))"
  :type '(choice (const :tag "Prompt for a file" nil) function)
  :group 'mp)

(defcustom mp-svg-overlay-line-trim '(0 . 0)
  "Dotted pair (LEFT . RIGHT) of characters left uncovered by line overlays.
LEFT characters at the start of the line and RIGHT characters at the end
are not covered by `mp-svg-overlay-line-at-point'.  The default (0 . 0)
covers the entire line."
  :type '(cons integer integer)
  :group 'mp)

(defvar mp-tex-preview-last-error nil
  "Last error string from rendering a TeX preview, or nil.")

(defvar mp-tex-preview-map
  (let ((keymap (make-keymap)))
    (suppress-keymap keymap t)
    (define-key keymap (kbd "<delete>")       #'mp-tex-preview-clear-at-point)
    (define-key keymap (kbd "<backspace>")    #'mp-tex-preview-clear-at-point)
    (define-key keymap (kbd "SPC")            #'mp-tex-preview-clear-at-point)
    (define-key keymap (kbd "RET")            #'mp-tex-preview-clear-at-point)
    (define-key keymap (kbd "<mouse-1>")      #'mp-tex-preview-clear-at-point)
    (define-key keymap (kbd "<C-delete>")     #'mp-tex-preview-clear-all)
    (define-key keymap (kbd "<C-backspace>")  #'mp-tex-preview-clear-all)
    (define-key keymap (kbd "<C-mouse-1>")    #'mp-tex-preview-clear-all)
    (define-key keymap (kbd "+")              #'mp-tex-preview-increment-scale)
    (define-key keymap (kbd "p")              #'mp-tex-preview-increment-scale)
    (define-key keymap (kbd "-")              #'mp-tex-preview-decrement-scale)
    (define-key keymap (kbd "n")              #'mp-tex-preview-decrement-scale)
    (define-key keymap (kbd "<C-return>")     #'mp-tex-preview-copy-svg)
    (define-key keymap (kbd "C-SPC")          #'mp-tex-preview-copy-svg)
    keymap)
  "Keymap active on MicroPost TeX preview overlays.")

(put 'mp-tex-preview 'keymap mp-tex-preview-map)
(put 'mp-tex-preview 'evaporate t)
(put 'mp-tex-preview 'help-echo
     "mouse-1: remove preview; +/-: scale; C-return: copy SVG")
(put 'mp-tex-preview 'mouse-face 'highlight)

;;; --- scanning helpers ------------------------------------------------------

(defun mp-tex-preview--escaped-p (pos)
  "Return non-nil if position POS is preceded by an odd number of backslashes."
  (let ((n 0)
        (p (1- pos)))
    (while (and (>= p (point-min))
                (eq (char-after p) ?\\))
      (setq n (1+ n)
            p (1- p)))
    (cl-oddp n)))

(defun mp-tex-preview--in-comment-p (pos)
  "Return non-nil if POS lies after an unescaped `%' on its line."
  (save-excursion
    (goto-char (line-beginning-position))
    (let ((limit (min pos (line-end-position)))
          (found nil))
      (while (and (not found)
                  (search-forward "%" limit t))
        (let ((p (1- (point))))
          (unless (mp-tex-preview--escaped-p p)
            (setq found t))))
      found)))

(defun mp-tex-preview--matchers ()
  "Build the ordered list of active math matchers."
  (append
   (mapcar (lambda (pair)
             (list :kind 'delim
                   :left (car pair)
                   :right (cdr pair)
                   :display t))
           mp-tex-preview-display-delimiters)
   (mapcar (lambda (pair)
             (list :kind 'delim
                   :left (car pair)
                   :right (cdr pair)
                   :display nil))
           mp-tex-preview-inline-delimiters)
   (mapcar (lambda (env)
             (list :kind 'env
                   :left (concat "\\begin{" env "}")
                   :right (concat "\\end{" env "}")
                   :display t))
           mp-tex-preview-display-environments)
   (mapcar (lambda (env)
             (list :kind 'env
                   :left (concat "\\begin{" env "}")
                   :right (concat "\\end{" env "}")
                   :display nil))
           mp-tex-preview-inline-environments)))

(defun mp-tex-preview--find-start (from end str)
  "Find the next usable occurrence of literal STR from FROM before END."
  (let (found)
    (save-excursion
      (goto-char from)
      (while (and (not found)
                  (search-forward str end t))
        (let ((p (- (point) (length str))))
          (when (and (not (mp-tex-preview--escaped-p p))
                     (not (and mp-tex-preview-ignore-comments
                               (mp-tex-preview--in-comment-p p))))
            (setq found p)))))
    found))

(defun mp-tex-preview--find-close (from end str)
  "Find the next unescaped occurrence of literal STR from FROM before END.
Return the position just after STR, or nil."
  (let (found)
    (save-excursion
      (goto-char from)
      (while (and (not found)
                  (search-forward str end t))
        (let ((p (- (point) (length str))))
          (unless (mp-tex-preview--escaped-p p)
            (setq found (point))))))
    found))

(defun mp-tex-preview--next-start (from end matchers)
  "Find the earliest matcher start at or after FROM before END.
Return (START . MATCHER), preferring the longest left delimiter on ties."
  (let (best)
    (dolist (m matchers)
      (let ((p (mp-tex-preview--find-start from end (plist-get m :left))))
        (when p
          (if (or (null best)
                  (< p (car best))
                  (and (= p (car best))
                       (> (length (plist-get m :left))
                          (length (plist-get (cdr best) :left)))))
              (setq best (cons p m))))))
    best))

(defun mp-tex-preview--normalise (string)
  "Trim STRING and replace line breaks with spaces."
  (string-trim (replace-regexp-in-string "\r?\n" " " string)))

(defun mp-tex-preview--scan (beg end)
  "Find TeX math snippets in buffer region BEG..END.
Return a list of plists with :beg, :end, :content, :display and :kind."
  (let ((matchers (mp-tex-preview--matchers))
        (pos beg)
        matches)
    (save-excursion
      (while (< pos end)
        (let ((next (mp-tex-preview--next-start pos end matchers)))
          (if (null next)
              (setq pos end)
            (let* ((start (car next))
                   (m (cdr next))
                   (left (plist-get m :left))
                   (right (plist-get m :right))
                   (kind (plist-get m :kind))
                   (close (mp-tex-preview--find-close
                           (+ start (length left)) end right)))
              (if (null close)
                  (setq pos (+ start (length left)))
                (let* ((content
                        (if (eq kind 'env)
                            (buffer-substring-no-properties start close)
                          (buffer-substring-no-properties
                           (+ start (length left))
                           (- close (length right)))))
                       (content (mp-tex-preview--normalise content)))
                  (when (> (length content) 0)
                    (push (list :beg start
                                :end close
                                :content content
                                :display (plist-get m :display)
                                :kind kind)
                          matches))
                  (setq pos close))))))))
    (nreverse matches)))

;;; --- rendering / overlays --------------------------------------------------

(defun mp-tex-preview--font-size ()
  "Return the MicroTeX font size to use for new previews."
  (or mp-tex-preview-font-size
      (let ((h (ignore-errors (default-font-height))))
        (if (and (numberp h) (> h 4))
            (max 8 (round h))
          20))))

(defun mp-tex-preview--face-color (attribute)
  "Return the default face colour for ATTRIBUTE, or nil if unspecified."
  (let ((c (ignore-errors (face-attribute 'default attribute))))
    (and (stringp c)
         (not (string-empty-p c))
         (not (string-equal-ignore-case c "unspecified"))
         c)))

(defun mp-tex-preview--foreground ()
  "Return the foreground colour to apply to preview SVGs, or nil."
  (cond
   ((stringp mp-tex-preview-foreground) mp-tex-preview-foreground)
   ((null mp-tex-preview-foreground)
    (mp-tex-preview--face-color :foreground))
   (t nil)))

(defun mp-tex-preview--background ()
  "Return the background colour to pass to MicroPost, or nil."
  (cond
   ((stringp mp-tex-preview-background) mp-tex-preview-background)
   ((eq mp-tex-preview-background 'auto)
    (mp-tex-preview--face-color :background))
   (t nil)))

(defun mp-tex-preview--recolour (svg)
  "Apply `mp-tex-preview-foreground' to black SVG paths in SVG."
  (let ((fg (mp-tex-preview--foreground)))
    (if fg
        (let ((case-fold-search t))
          (replace-regexp-in-string "#000000" fg svg t t))
      svg)))

(defun mp-tex-preview--render-snippet (content display)
  "Render TeX CONTENT, using display style when DISPLAY is non-nil.
Return the SVG string, or nil on error."
  (condition-case err
      (let* ((size (mp-tex-preview--font-size))
             (bg (mp-tex-preview--background))
             (svg (micropost-render content "tex" "svg" size
                                    "math" (and display t) nil bg)))
        (setq mp-tex-preview-last-error nil)
        (mp-tex-preview--recolour svg))
    (error
     (setq mp-tex-preview-last-error (error-message-string err))
     (message "mp-tex-preview: %s" mp-tex-preview-last-error)
     nil)))

(defun mp-tex-preview--make-image (svg scale)
  "Create a preview image from SVG at SCALE."
  (let ((props (list :scale scale
                     :ascent mp-tex-preview-ascent
                     :pointer 'hand)))
    (when mp-tex-preview-margin
      (setq props (append props (list :margin mp-tex-preview-margin))))
    (apply #'create-image svg 'svg t props)))

(defun mp-tex-preview--overlays (beg end)
  "Return MicroPost preview overlays in BEG..END, sorted by position."
  (let ((found (if (= beg end)
                   (overlays-at beg)
                 (overlays-in beg end))))
    (sort (cl-remove-if-not (lambda (o) (overlay-get o 'mp-tex-preview))
                            found)
          (lambda (a b)
            (< (overlay-start a) (overlay-start b))))))

(defun mp-tex-preview--overlapped-p (beg end)
  "Return non-nil if a preview overlay already overlaps BEG..END."
  (cl-some (lambda (o) (overlay-get o 'mp-tex-preview))
           (overlays-in beg end)))

(defun mp-tex-preview--set-overlay-scale (o scale)
  "Set preview overlay O to SCALE and refresh its image."
  (let ((scale (max mp-tex-preview-min-scale scale))
        (svg (overlay-get o 'mp-tex-preview-svg)))
    (overlay-put o 'mp-tex-preview-scale scale)
    (overlay-put o 'display (mp-tex-preview--make-image svg scale))
    (move-overlay o (overlay-start o) (overlay-end o))
    scale))

(defun mp-tex-preview--install-overlay (beg end svg source display &optional scale)
  "Create a MicroPost preview overlay over BEG..END showing SVG.
SOURCE is stored for copying/identification and DISPLAY is stored as
metadata.  SCALE defaults to `mp-tex-preview-scale'.  Return the new overlay."
  (let ((o (make-overlay beg end nil t nil)))
    (condition-case err
        (progn
          (overlay-put o 'mp-tex-preview t)
          (overlay-put o 'category 'mp-tex-preview)
          (overlay-put o 'priority 100)
          (overlay-put o 'mp-tex-preview-svg svg)
          (overlay-put o 'mp-tex-preview-source source)
          (overlay-put o 'mp-tex-preview-display display)
          (mp-tex-preview--set-overlay-scale o (or scale mp-tex-preview-scale))
          o)
      (error
       (delete-overlay o)
       (signal (car err) (cdr err))))))
(defun mp-tex-preview--make-overlay (m)
  "Render match plist M and return its preview overlay, or nil."
  (let* ((beg (plist-get m :beg))
         (end (plist-get m :end))
         (content (plist-get m :content))
         (display (plist-get m :display)))
    (unless (mp-tex-preview--overlapped-p beg end)
      (let ((svg (mp-tex-preview--render-snippet content display)))
        (when svg
          (mp-tex-preview--install-overlay beg end svg content display))))))

(defun mp-tex-preview--preview-matches (matches)
  "Preview MATCHES, returning the number of new overlays."
  (let ((count 0))
    (dolist (m matches)
      (when (mp-tex-preview--make-overlay m)
        (setq count (1+ count))))
    count))

(defun mp-tex-preview--preview-region (beg end)
  "Preview TeX math snippets in BEG..END."
  (mp-tex-preview--preview-matches (mp-tex-preview--scan beg end)))

;;;###autoload
(defun mp-tex-preview-region (beg end)
  "Preview TeX math snippets in region BEG..END."
  (interactive "r")
  (deactivate-mark)
  (mp-tex-preview--preview-region beg end))

;;;###autoload
(defun mp-tex-preview-all ()
  "Preview TeX math snippets in the current buffer."
  (interactive)
  (mp-tex-preview--preview-region (point-min) (point-max)))

;;;###autoload
(defun mp-tex-preview-at-point ()
  "Preview the TeX math snippet at point."
  (interactive)
  (let ((pt (point))
        (count 0))
    (dolist (m (mp-tex-preview--scan (point-min) (point-max)))
      (when (and (<= (plist-get m :beg) pt)
                 (< pt (plist-get m :end)))
        (when (mp-tex-preview--make-overlay m)
          (setq count (1+ count)))))
    count))

;;;###autoload
(defun mp-tex-preview-clear-region (beg end)
  "Remove preview overlays overlapping region BEG..END."
  (interactive "r")
  (deactivate-mark)
  (let ((overlays (mp-tex-preview--overlays beg end)))
    (dolist (o overlays)
      (delete-overlay o))
    (length overlays)))

;;;###autoload
(defun mp-tex-preview-clear-at-point ()
  "Remove preview overlays at point."
  (interactive)
  (let ((overlays (mp-tex-preview--overlays (point) (point))))
    (dolist (o overlays)
      (delete-overlay o))
    (length overlays)))

;;;###autoload
(defun mp-tex-preview-clear-all ()
  "Remove all MicroPost preview overlays in the current buffer."
  (interactive)
  (mp-tex-preview-clear-region (point-min) (point-max)))

(defun mp-tex-preview--prefix-count (n)
  "Normalise interactive prefix argument N to a positive count."
  (if (and (integerp n) (> n 0)) n 1))

(defun mp-tex-preview--adjust-overlays (overlays delta)
  "Adjust scale of OVERLAYS by DELTA; return the number adjusted."
  (let ((count 0))
    (dolist (o overlays)
      (when (overlay-buffer o)
        (mp-tex-preview--set-overlay-scale
         o (+ (or (overlay-get o 'mp-tex-preview-scale) mp-tex-preview-scale)
               delta))
        (setq count (1+ count))))
    count))

(defun mp-tex-preview--adjust-at-point (delta)
  "Adjust scale of previews at point by DELTA."
  (mp-tex-preview--adjust-overlays
   (mp-tex-preview--overlays (point) (point)) delta))

;;;###autoload
(defun mp-tex-preview-increment-scale (&optional n)
  "Enlarge the preview at point by N steps of `mp-tex-preview-scale-increment'."
  (interactive "p")
  (mp-tex-preview--adjust-at-point
   (* (mp-tex-preview--prefix-count n) mp-tex-preview-scale-increment)))

;;;###autoload
(defun mp-tex-preview-decrement-scale (&optional n)
  "Shrink the preview at point by N steps of `mp-tex-preview-scale-increment'."
  (interactive "p")
  (mp-tex-preview--adjust-at-point
   (- (* (mp-tex-preview--prefix-count n) mp-tex-preview-scale-increment))))

;;;###autoload
(defun mp-tex-preview-increment-scale-in-region (beg end &optional n)
  "Enlarge previews in region BEG..END by N scale steps."
  (interactive "r\np")
  (deactivate-mark)
  (mp-tex-preview--adjust-overlays
   (mp-tex-preview--overlays beg end)
   (* (mp-tex-preview--prefix-count n) mp-tex-preview-scale-increment)))

;;;###autoload
(defun mp-tex-preview-decrement-scale-in-region (beg end &optional n)
  "Shrink previews in region BEG..END by N scale steps."
  (interactive "r\np")
  (deactivate-mark)
  (mp-tex-preview--adjust-overlays
   (mp-tex-preview--overlays beg end)
   (- (* (mp-tex-preview--prefix-count n) mp-tex-preview-scale-increment))))

;;;###autoload
(defun mp-tex-preview-increment-scale-everywhere (&optional n)
  "Enlarge all previews in the current buffer by N scale steps."
  (interactive "p")
  (mp-tex-preview--adjust-overlays
   (mp-tex-preview--overlays (point-min) (point-max))
   (* (mp-tex-preview--prefix-count n) mp-tex-preview-scale-increment)))

;;;###autoload
(defun mp-tex-preview-decrement-scale-everywhere (&optional n)
  "Shrink all previews in the current buffer by N scale steps."
  (interactive "p")
  (mp-tex-preview--adjust-overlays
   (mp-tex-preview--overlays (point-min) (point-max))
   (- (* (mp-tex-preview--prefix-count n) mp-tex-preview-scale-increment))))

;;;###autoload
(defun mp-tex-preview-copy-svg ()
  "Copy the SVG of the preview at point to the kill ring."
  (interactive)
  (let ((o (car (mp-tex-preview--overlays (point) (point)))))
    (if (not o)
        (progn (message "No MicroPost preview at point") nil)
      (let ((svg (overlay-get o 'mp-tex-preview-svg)))
        (kill-new svg)
        (message "Preview SVG copied to kill ring")
        svg))))

;;; --- full-line SVG overlays ------------------------------------------------

(defun mp-svg-overlay-line--trim ()
  "Return the validated (LEFT . RIGHT) trim pair."
  (let ((trim mp-svg-overlay-line-trim))
    (unless (and (consp trim)
                 (integerp (car trim))
                 (integerp (cdr trim)))
      (user-error "`mp-svg-overlay-line-trim' must be a dotted pair of integers"))
    (cons (max 0 (car trim)) (max 0 (cdr trim)))))

(defun mp-svg-overlay-line--finder-file ()
  "Resolve a file name using `mp-svg-overlay-line-file-function', or nil."
  (let ((finder mp-svg-overlay-line-file-function))
    (cond
     ((null finder) nil)
     ((functionp finder)
      (let ((f (funcall finder)))
        (and (stringp f) (not (string-empty-p f)) f)))
     ((stringp finder)
      (unless (string-empty-p finder) finder))
     (t
      (user-error "`mp-svg-overlay-line-file-function' must be a function or nil")))))

(defun mp-svg-overlay-line--prompt-file (&optional directory)
  "Prompt for an SVG file with `completing-read', allowing directory navigation.
DIRECTORY is the directory to start in; when nil, use the buffer's file
directory or `default-directory'.  Directories are shown in completions and
selecting one continues prompting inside it; non-directory entries are
filtered to `.svg' files."
  (let* ((dir (file-name-as-directory
               (or directory
                   (and buffer-file-name
                        (file-name-directory buffer-file-name))
                   default-directory)))
         (default-directory dir)
         (predicate (lambda (name)
                      (or (string-suffix-p "/" name)
                          (let ((case-fold-search t))
                            (string-match-p "\\.svg\\'" name)))))
         (initial (file-name-as-directory (abbreviate-file-name dir)))
         (name (completing-read "SVG file: "
                                #'completion-file-name-table
                                predicate nil initial 'file-name-history))
         (full (expand-file-name (substitute-in-file-name name) dir)))
    (if (file-directory-p full)
        (mp-svg-overlay-line--prompt-file (file-name-as-directory full))
      full)))

(defun mp-svg-overlay-line--parse-length (value)
  "Parse an SVG length VALUE and return a number of CSS pixels, or nil."
  (when (stringp value)
    (let ((case-fold-search t))
      (when (string-match
             "\\`[ \t\r\n]*\\([0-9]+\\(?:\\.[0-9]*\\)?\\)[ \t\r\n]*\\([a-z%]*\\)"
             value)
        (let ((n (string-to-number (match-string 1 value)))
              (unit (downcase (match-string 2 value))))
          (cond
           ((member unit '("" "px")) n)
           ((string= unit "pt") (* n (/ 96.0 72.0)))
           ((string= unit "pc") (* n 16.0))
           ((string= unit "in") (* n 96.0))
           ((string= unit "cm") (* n (/ 96.0 2.54)))
           ((string= unit "mm") (* n (/ 96.0 25.4)))
           ((string= unit "%") nil)
           (t n)))))))

(defun mp-svg-overlay-line--svg-size (svg)
  "Return the natural (WIDTH . HEIGHT) of SVG in pixels, or nil.
Reads the `<svg>' width/height/viewBox attributes without needing a
graphical frame."
  (when (and (stringp svg)
             (string-match "<svg\\b[^>]*>" svg))
    (let* ((tag (match-string 0 svg))
           (attr (lambda (name)
                   (let ((case-fold-search t))
                     (when (string-match
                            (concat "[ \t\r\n]+" (regexp-quote name)
                                    "[ \t\r\n]*=[ \t\r\n]*[\"']\\([^\"']+\\)[\"']")
                            tag)
                       (match-string 1 tag)))))
           (width (mp-svg-overlay-line--parse-length (funcall attr "width")))
           (height (mp-svg-overlay-line--parse-length (funcall attr "height")))
           (viewbox (funcall attr "viewBox"))
           vw vh)
      (when viewbox
        (let ((nums (mapcar #'string-to-number
                            (split-string viewbox "[\t\r\n ,]+" t))))
          (when (and (= (length nums) 4)
                     (> (nth 2 nums) 0))
            (setq vw (nth 2 nums)
                  vh (nth 3 nums)))))
      (let ((w (or width vw))
            (h (or height vh)))
        (when (and w (> w 0))
          (cons w (or h w)))))))

(defun mp-svg-overlay-line--char-width ()
  "Return the default character width in pixels for the current window."
  (let ((w (ignore-errors (window-font-width nil 'default))))
    (if (and (numberp w) (> w 0))
        w
      (let ((f (ignore-errors (frame-char-width))))
        (if (and (numberp f) (> f 0)) f 1)))))

(defun mp-svg-overlay-line--width-columns (trim)
  "Return the number of columns the line image should span.
TRIM is the requested (LEFT . RIGHT) dotted pair; the image is scaled to
`fill-column' minus those trimmed columns, with at least one column."
  (let* ((fill (max 1 (or fill-column 70)))
         (left (min (car trim) (max 0 (1- fill))))
         (right (min (cdr trim) (max 0 (- fill left 1)))))
    (max 1 (- fill left right))))

(defun mp-svg-overlay-line--fit-scale (svg columns)
  "Return the image scale that fits SVG into COLUMNS characters.
Aspect ratio is preserved because image scaling is uniform."
  (let* ((size (mp-svg-overlay-line--svg-size svg))
         (natural-width (car-safe size))
         (target-width (* (max 1 columns)
                          (mp-svg-overlay-line--char-width))))
    (if (and natural-width (> natural-width 0) (> target-width 0))
        (* mp-tex-preview-scale (/ target-width (float natural-width)))
      mp-tex-preview-scale)))

;;;###autoload
(defun mp-svg-overlay-line-at-point (&optional file)
  "Overlay an SVG FILE over the current line.
FILE is resolved from `mp-svg-overlay-line-file-function' when called
interactively or without FILE; if that is nil (or returns nil), prompt
with `completing-read'.  `mp-svg-overlay-line-trim' is a dotted pair
(LEFT . RIGHT) of characters to leave uncovered at the two ends of the
line.  The image is scaled uniformly to span the remaining `fill-column'
width (keeping its aspect ratio), and short lines still get an overlay
covering at least one character.  Any previous MicroPost preview overlays
on the line are replaced.  The resulting overlay supports the same clear,
scale and copy commands as TeX preview overlays."
  (interactive)
  (let* ((trim (mp-svg-overlay-line--trim))
         (left (car trim))
         (right (cdr trim))
         (line-beg (line-beginning-position))
         (line-end (line-end-position))
         (line-len (- line-end line-beg))
         (eff-left (if (> line-len 0)
                       (min left (1- line-len))
                     0))
         (eff-right (if (> line-len 0)
                        (min right (max 0 (- line-len eff-left 1)))
                      0))
         (beg (+ line-beg eff-left))
         (end (- line-end eff-right))
         (resolved (or (and (stringp file) file)
                       (mp-svg-overlay-line--finder-file)
                       (mp-svg-overlay-line--prompt-file)))
         (file (expand-file-name resolved)))
    (unless (file-readable-p file)
      (user-error "SVG file is not readable: %s" file))
    (let* ((svg (with-temp-buffer
                  (insert-file-contents file)
                  (buffer-string)))
           (columns (mp-svg-overlay-line--width-columns trim))
           (scale (mp-svg-overlay-line--fit-scale svg columns))
           (old-overlays (mp-tex-preview--overlays line-beg line-end)))
      (condition-case err
          (let ((mp-tex-preview-min-scale
                 (min mp-tex-preview-min-scale (max 0.001 scale)))
                (o (mp-tex-preview--install-overlay beg end svg file nil scale)))
            (overlay-put o 'mp-svg-overlay-line t)
            (overlay-put o 'mp-svg-overlay-line-file file)
            (dolist (old old-overlays)
              (unless (eq old o)
                (delete-overlay old)))
            o)
        (error
         (user-error "Cannot display SVG %s: %s"
                     file (error-message-string err)))))))

(defun mp-svg-overlay-line--overlays (beg end)
  "Return full-line SVG overlays in BEG..END, sorted by position."
  (let ((found (if (= beg end)
                   (overlays-at beg)
                 (overlays-in beg end))))
    (sort (cl-remove-if-not (lambda (o) (overlay-get o 'mp-svg-overlay-line))
                            found)
          (lambda (a b)
            (< (overlay-start a) (overlay-start b))))))

;;;###autoload
(defun mp-svg-overlay-line-clear-region (beg end)
  "Remove full-line SVG overlays overlapping region BEG..END.
TeX preview overlays are left untouched.  Return the number removed."
  (interactive "r")
  (deactivate-mark)
  (let ((overlays (mp-svg-overlay-line--overlays beg end)))
    (dolist (o overlays)
      (delete-overlay o))
    (length overlays)))

;;;###autoload
(defun mp-svg-overlay-line-clear-at-point ()
  "Remove full-line SVG overlays at point.
TeX preview overlays are left untouched.  Return the number removed."
  (interactive)
  (let ((overlays (mp-svg-overlay-line--overlays (point) (point))))
    (dolist (o overlays)
      (delete-overlay o))
    (length overlays)))

;;;###autoload
(defun mp-svg-overlay-line-clear-all ()
  "Remove all full-line SVG overlays in the current buffer.
TeX preview overlays are left untouched.  Return the number removed."
  (interactive)
  (let ((overlays (mp-svg-overlay-line--overlays (point-min) (point-max))))
    (dolist (o overlays)
      (delete-overlay o))
    (length overlays)))

;;; --- compatibility aliases -------------------------------------------------

(defalias 'mp-preview-all #'mp-tex-preview-all
  "Alias for `mp-tex-preview-all'.")
(defalias 'mp-preview-region #'mp-tex-preview-region
  "Alias for `mp-tex-preview-region'.")
(defalias 'mp-preview-at-point #'mp-tex-preview-at-point
  "Alias for `mp-tex-preview-at-point'.")
(defalias 'mp-preview-clear-all #'mp-tex-preview-clear-all
  "Alias for `mp-tex-preview-clear-all'.")
(defalias 'mp-preview-clear-region #'mp-tex-preview-clear-region
  "Alias for `mp-tex-preview-clear-region'.")
(defalias 'mp-preview-clear-at-point #'mp-tex-preview-clear-at-point
  "Alias for `mp-tex-preview-clear-at-point'.")
(defalias 'mp-preview-increment-scale #'mp-tex-preview-increment-scale
  "Alias for `mp-tex-preview-increment-scale'.")
(defalias 'mp-preview-decrement-scale #'mp-tex-preview-decrement-scale
  "Alias for `mp-tex-preview-decrement-scale'.")
(defalias 'mp-preview-increment-scale-in-region
  #'mp-tex-preview-increment-scale-in-region
  "Alias for `mp-tex-preview-increment-scale-in-region'.")
(defalias 'mp-preview-decrement-scale-in-region
  #'mp-tex-preview-decrement-scale-in-region
  "Alias for `mp-tex-preview-decrement-scale-in-region'.")
(defalias 'mp-preview-increment-scale-everywhere
  #'mp-tex-preview-increment-scale-everywhere
  "Alias for `mp-tex-preview-increment-scale-everywhere'.")
(defalias 'mp-preview-decrement-scale-everywhere
  #'mp-tex-preview-decrement-scale-everywhere
  "Alias for `mp-tex-preview-decrement-scale-everywhere'.")
(defalias 'mp-tex-preview-increment-scale-at-point
  #'mp-tex-preview-increment-scale
  "Alias for `mp-tex-preview-increment-scale'.")
(defalias 'mp-tex-preview-decrement-scale-at-point
  #'mp-tex-preview-decrement-scale
  "Alias for `mp-tex-preview-decrement-scale'.")
(defalias 'mp-preview-increment-scale-at-point
  #'mp-tex-preview-increment-scale
  "Alias for `mp-tex-preview-increment-scale'.")
(defalias 'mp-preview-decrement-scale-at-point
  #'mp-tex-preview-decrement-scale
  "Alias for `mp-tex-preview-decrement-scale'.")
(defalias 'mp-preview-copy-svg #'mp-tex-preview-copy-svg
  "Alias for `mp-tex-preview-copy-svg'.")
(defalias 'mp-tex-preview-copy-svg-at-point
  #'mp-tex-preview-copy-svg
  "Alias for `mp-tex-preview-copy-svg'.")
(defalias 'mp-tex-preview-clear-buffer #'mp-tex-preview-clear-all
  "Alias for `mp-tex-preview-clear-all'.")
(defalias 'mp-preview-clear-buffer #'mp-tex-preview-clear-all
  "Alias for `mp-tex-preview-clear-all'.")

(provide 'micropost)
;;; micropost.el ends here
