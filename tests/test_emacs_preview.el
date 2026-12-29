;;; test_emacs_preview.el --- ERT tests for the MicroPost mp- preview library -*- lexical-binding: t; -*-

(require 'ert)

(defmacro mp-test--with-buffer (text &rest body)
  "Run BODY in a temporary buffer containing TEXT."
  (declare (indent 1))
  `(with-temp-buffer
     (insert ,text)
     (goto-char (point-min))
     ,@body))

(defun mp-test--overlay-sources ()
  "Return the rendered sources of preview overlays in the current buffer."
  (mapcar (lambda (o) (overlay-get o 'mp-tex-preview-source))
          (mp-tex-preview--overlays (point-min) (point-max))))

(defun mp-test--scale-of (source)
  "Return the preview scale of the overlay whose source is SOURCE."
  (cl-find-if (lambda (o)
                (equal (overlay-get o 'mp-tex-preview-source) source))
              (mp-tex-preview--overlays (point-min) (point-max))))

(ert-deftest mp-tex-preview-extract-and-render-all ()
  (mp-test--with-buffer
      (concat "Inline $x^2$ and display $$\\int_0^1 x^2\\,dx$$ plus \\(a+b\\)\n"
              "and \\[c^2\\] and\n"
              "\\begin{equation}\n  y = mx + b\n\\end{equation}\n"
              "Cost \\$5.  A comment % $ignored$\n"
              "\\begin{align*}\n  a &= b \\\\\n  c &= d\n\\end{align*}\n")
    (should (= (mp-tex-preview-all) 6))
    (let ((overlays (mp-tex-preview--overlays (point-min) (point-max))))
      (should (= (length overlays) 6))
      (dolist (o overlays)
        (should (imagep (overlay-get o 'display)))
        (should (eq (overlay-get o 'mp-tex-preview) t))
        (should (eq (overlay-get o 'category) 'mp-tex-preview))
        (should (string-prefix-p "<svg" (overlay-get o 'mp-tex-preview-svg))))
      (let ((sources (mp-test--overlay-sources)))
        (should (member "x^2" sources))
        (should (member "\\int_0^1 x^2\\,dx" sources))
        (should (member "a+b" sources))
        (should (member "c^2" sources))
        (should (cl-some (lambda (s) (string-prefix-p "\\begin{equation}" s))
                         sources))
        (should (cl-some (lambda (s) (string-prefix-p "\\begin{align*}" s))
                         sources))))
    ;; Second invocation must not duplicate overlays.
    (should (= (mp-tex-preview-all) 0))
    (should (= (length (mp-tex-preview--overlays (point-min) (point-max))) 6))))

(ert-deftest mp-tex-preview-at-point-and-region ()
  (mp-test--with-buffer "one $a$ middle $$b^2$$ end $c$"
    (search-forward "b^2")
    (backward-char)
    (should (= (mp-tex-preview-at-point) 1))
    (should (= (length (mp-tex-preview--overlays (point-min) (point-max))) 1))
    (let ((o (car (mp-tex-preview--overlays (point-min) (point-max)))))
      (should (equal (overlay-get o 'mp-tex-preview-source) "b^2"))
      (should (eq (overlay-get o 'mp-tex-preview-display) t))
      (should (equal (buffer-substring-no-properties
                      (overlay-start o) (overlay-end o))
                     "$$b^2$$")))
    ;; Already previewed: no duplicate.
    (should (= (mp-tex-preview-at-point) 0))
    (goto-char (point-min))
    (search-forward "$a$")
    (backward-char)
    (should (= (mp-preview-at-point) 1))
    (mp-tex-preview-clear-all)
    (should (= (length (mp-tex-preview--overlays (point-min) (point-max))) 0))
    ;; Region preview only renders snippets fully inside the scan region.
    (goto-char (point-min))
    (search-forward "$a$")
    (let ((a-end (point)))
      (search-backward "$a$")
      (let ((a-beg (point)))
        (should (= (mp-tex-preview-region a-beg a-end) 1))))
    (goto-char (point-min))
    (search-forward "$$b^2$$")
    (let ((b-end (point)))
      (search-backward "$$b^2$$")
      (let ((b-beg (point)))
        (should (= (mp-tex-preview-region b-beg b-end) 1))))
    (should (= (length (mp-tex-preview--overlays (point-min) (point-max))) 2))
    (should (= (mp-tex-preview-all) 1))
    (should (= (length (mp-tex-preview--overlays (point-min) (point-max))) 3))))

(ert-deftest mp-tex-preview-clear-variants ()
  (mp-test--with-buffer "one $a$ two $b$ three $c$"
    (should (= (mp-tex-preview-all) 3))
    (search-forward "two $b$")
    (backward-char 2)
    (should (= (mp-tex-preview-clear-at-point) 1))
    (should (= (length (mp-tex-preview--overlays (point-min) (point-max))) 2))
    (should (equal (mp-test--overlay-sources) '("a" "c")))
    ;; Region covering the first preview removes it.
    (let ((pos (point-min)))
      (goto-char (point-min))
      (search-forward "$a$")
      (should (= (mp-tex-preview-clear-region pos (point)) 1)))
    (should (= (length (mp-tex-preview--overlays (point-min) (point-max))) 1))
    (should (= (mp-tex-preview-clear-all) 1))
    (should (= (length (mp-tex-preview--overlays (point-min) (point-max))) 0))
    (should (= (mp-tex-preview-clear-all) 0))))

(ert-deftest mp-tex-preview-scale-commands-and-aliases ()
  (mp-test--with-buffer "$a$ $b$ $c$"
    (should (= (mp-tex-preview-all) 3))
    (goto-char (point-min))
    (search-forward "$a$")
    (backward-char)
    (let ((old-image (overlay-get (mp-test--scale-of "a") 'display)))
      (mp-tex-preview-increment-scale)
      (should (= (overlay-get (mp-test--scale-of "a") 'mp-tex-preview-scale) 1.1))
      (should-not (eq old-image (overlay-get (mp-test--scale-of "a") 'display))))
    (mp-tex-preview-increment-scale 2)
    (should (= (overlay-get (mp-test--scale-of "a") 'mp-tex-preview-scale) 1.3))
    (mp-tex-preview-decrement-scale)
    (should (= (overlay-get (mp-test--scale-of "a") 'mp-tex-preview-scale) 1.2))
    ;; Region scale on a and b.
    (let ((a (mp-test--scale-of "a"))
          (b (mp-test--scale-of "b")))
      (mp-tex-preview-increment-scale-in-region
       (overlay-start a) (overlay-end b))
      (should (= (overlay-get (mp-test--scale-of "a") 'mp-tex-preview-scale) 1.3))
      (should (= (overlay-get (mp-test--scale-of "b") 'mp-tex-preview-scale) 1.1))
      (should (= (overlay-get (mp-test--scale-of "c") 'mp-tex-preview-scale) 1.0))
      (mp-preview-decrement-scale-in-region
       (overlay-start a) (overlay-end b))
      (should (= (overlay-get (mp-test--scale-of "a") 'mp-tex-preview-scale) 1.2))
      (should (= (overlay-get (mp-test--scale-of "b") 'mp-tex-preview-scale) 1.0)))
    ;; At-point aliases.
    (goto-char (overlay-start (mp-test--scale-of "b")))
    (mp-preview-increment-scale-at-point)
    (should (= (overlay-get (mp-test--scale-of "b") 'mp-tex-preview-scale) 1.1))
    (mp-tex-preview-decrement-scale-at-point)
    (should (= (overlay-get (mp-test--scale-of "b") 'mp-tex-preview-scale) 1.0))
    ;; Everywhere scale commands.
    (mp-tex-preview-increment-scale-everywhere)
    (should (= (overlay-get (mp-test--scale-of "a") 'mp-tex-preview-scale) 1.3))
    (should (= (overlay-get (mp-test--scale-of "b") 'mp-tex-preview-scale) 1.1))
    (should (= (overlay-get (mp-test--scale-of "c") 'mp-tex-preview-scale) 1.1))
    (mp-preview-decrement-scale-everywhere 2)
    (should (< (abs (- (overlay-get (mp-test--scale-of "a") 'mp-tex-preview-scale)
                       1.1)) 1e-9))
    (should (< (abs (- (overlay-get (mp-test--scale-of "b") 'mp-tex-preview-scale)
                       0.9)) 1e-9))
    (should (< (abs (- (overlay-get (mp-test--scale-of "c") 'mp-tex-preview-scale)
                       0.9)) 1e-9))
    ;; Clamping to minimum scale.
    (let ((mp-tex-preview-min-scale 0.5))
      (mp-preview-decrement-scale-everywhere 100)
      (should (= (overlay-get (mp-test--scale-of "a") 'mp-tex-preview-scale) 0.5))))
  (dolist (sym '(mp-preview-all
                 mp-preview-region
                 mp-preview-at-point
                 mp-preview-clear-all
                 mp-preview-clear-region
                 mp-preview-clear-at-point
                 mp-preview-increment-scale
                 mp-preview-decrement-scale
                 mp-preview-increment-scale-everywhere
                 mp-preview-decrement-scale-everywhere
                 mp-preview-increment-scale-in-region
                 mp-preview-decrement-scale-in-region
                 mp-preview-increment-scale-at-point
                 mp-preview-decrement-scale-at-point
                 mp-tex-preview-increment-scale-at-point
                 mp-tex-preview-decrement-scale-at-point
                 mp-tex-preview-copy-svg-at-point
                 mp-preview-copy-svg
                 mp-tex-preview-clear-buffer
                 mp-preview-clear-buffer))
    (should (fboundp sym))))

(ert-deftest mp-tex-preview-copy-svg-and-colours ()
  (mp-test--with-buffer "value $x^2$ here"
    (should (= (mp-tex-preview-all) 1))
    (goto-char (point-min))
    (search-forward "x^2")
    (backward-char)
    (let ((kill-ring nil))
      (should (stringp (mp-tex-preview-copy-svg)))
      (should (string-prefix-p "<svg" (current-kill 0)))))
  (mp-test--with-buffer "value $x$ here"
    (let ((mp-tex-preview-foreground "#123456")
          (mp-tex-preview-background "#abcdef"))
      (should (= (mp-tex-preview-all) 1))
      (let ((svg (overlay-get (car (mp-tex-preview--overlays (point-min) (point-max)))
                              'mp-tex-preview-svg)))
        (should (string-match-p "#123456" svg))
        (should (string-match-p "#abcdef" svg))
        (should-not (string-match-p "#000000" svg))))
    (mp-tex-preview-clear-all)))

(ert-deftest mp-tex-preview-module-options ()
  (should (string-prefix-p
           "<svg" (micropost-render "x^2+y^2" "tex" "svg" 20 "math" nil nil nil)))
  (should (string-prefix-p
           "<svg" (micropost-render "x^2+y^2" "tex" "svg" 20 "math" t nil nil)))
  (should (string-prefix-p
           "<svg" (micropost-render "Plain $x^2$" "tex" "svg" 20 "mixed" nil nil nil)))
  (should (string-prefix-p
           "<svg" (micropost-render "x^2" "tex" "svg" 20 "math" nil nil "#ffffff")))
  (should-error (micropost-render "x" "tex" "svg" 20 "bogus")))

(ert-deftest mp-svg-overlay-line-at-point-test ()
  (let ((svg-file (make-temp-file "mp-test-line-" nil ".svg")))
    (unwind-protect
        (progn
          (with-temp-file svg-file
            (insert "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"120\" height=\"24\" "
                    "viewBox=\"0 0 120 24\"><rect width=\"120\" height=\"24\" "
                    "fill=\"#336699\"/></svg>"))
          (mp-test--with-buffer "Alpha line here\nTarget line content\nOmega line\n"
            (forward-line 1)
            (forward-char 5)
            (let ((line-beg (line-beginning-position))
                  (line-end (line-end-position))
                  (mp-svg-overlay-line-file-function (lambda () svg-file))
                  (mp-svg-overlay-line-trim '(2 . 3)))
              (let ((o (mp-svg-overlay-line-at-point)))
                (should (overlayp o))
                (should (eq (overlay-get o 'mp-svg-overlay-line) t))
                (should (equal (overlay-get o 'mp-svg-overlay-line-file)
                               (expand-file-name svg-file)))
                (should (equal (overlay-get o 'mp-tex-preview-source)
                               (expand-file-name svg-file)))
                (should (imagep (overlay-get o 'display)))
                (should (= (overlay-start o) (+ line-beg 2)))
                (should (= (overlay-end o) (- line-end 3)))
                (should (equal (buffer-substring-no-properties
                                line-beg line-end)
                               "Target line content")))
              ;; Calling again replaces the overlay instead of stacking.
              (should (= (length (mp-tex-preview--overlays line-beg line-end)) 1))
              (let ((mp-svg-overlay-line-trim '(0 . 0)))
                (let ((o (mp-svg-overlay-line-at-point)))
                  (should (= (overlay-start o) line-beg))
                  (should (= (overlay-end o) line-end))
                  (should (= (length (mp-tex-preview--overlays line-beg line-end)) 1))))
              ;; Existing clear/scale commands work on the line overlay.
              (goto-char (1+ line-beg))
              (let* ((o (car (mp-tex-preview--overlays (point) (point))))
                     (base-scale (overlay-get o 'mp-tex-preview-scale)))
                (should o)
                (should (< (abs (- base-scale
                                   (/ (* fill-column
                                         (mp-svg-overlay-line--char-width))
                                      120.0)))
                           1e-6))
                (mp-tex-preview-increment-scale)
                (let ((o (car (mp-tex-preview--overlays (point) (point)))))
                  (should (< (abs (- (overlay-get o 'mp-tex-preview-scale)
                                     (+ base-scale 0.1)))
                             1e-6))))
              (should (= (mp-tex-preview-clear-at-point) 1))
              (should (= (length (mp-tex-preview--overlays line-beg line-end)) 0))))
          ;; Prompting path uses completing-read when no finder is set.
          (mp-test--with-buffer "Prompted line\n"
            (let ((mp-svg-overlay-line-file-function nil)
                  (mp-svg-overlay-line-trim '(0 . 0))
                  (prompt nil))
              (cl-letf (((symbol-function 'completing-read)
                         (lambda (p &rest _)
                           (setq prompt p)
                           svg-file)))
                (let ((o (mp-svg-overlay-line-at-point)))
                  (should (equal prompt "SVG file: "))
                  (should (overlayp o))
                  (should (equal (overlay-get o 'mp-svg-overlay-line-file)
                                 (expand-file-name svg-file)))))))
          ;; A finder returning nil also falls back to prompting.
          (mp-test--with-buffer "Fallback line\n"
            (let ((mp-svg-overlay-line-file-function (lambda () nil))
                  (mp-svg-overlay-line-trim '(0 . 0)))
              (cl-letf (((symbol-function 'completing-read)
                         (lambda (&rest _) svg-file)))
                (should (overlayp (mp-svg-overlay-line-at-point))))))
          ;; Missing files signal a user-error.
          (mp-test--with-buffer "Missing file line\n"
            (let ((mp-svg-overlay-line-file-function
                   (lambda () "/nonexistent/micropost-line.svg")))
              (should-error (mp-svg-overlay-line-at-point) :type 'user-error))))
      (delete-file svg-file))))

(ert-deftest mp-svg-overlay-line-completion-test ()
  (let ((dir (file-name-as-directory (make-temp-file "mp-test-complete-" t)))
        (svg-file (make-temp-file "mp-test-complete-" nil ".svg")))
    (unwind-protect
        (progn
          (with-temp-file svg-file
            (insert "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"40\" height=\"12\" "
                    "viewBox=\"0 0 40 12\"><rect width=\"40\" height=\"12\" fill=\"#000\"/></svg>"))
          (make-directory (expand-file-name "sub" dir))
          (with-temp-file (expand-file-name "visible.svg" dir) (insert "<svg/>"))
          (with-temp-file (expand-file-name "hidden.txt" dir) (insert "not svg"))
          (with-temp-file (expand-file-name "UPPER.SVG" dir) (insert "<svg/>"))
          (with-temp-buffer
            (insert "Overlay this line\n")
            (goto-char (point-min))
            (let* ((default-directory dir)
                   (calls 0)
                   (collection nil)
                   (predicate nil))
              (cl-letf (((symbol-function 'completing-read)
                         (lambda (_prompt coll pred &rest _)
                           (setq calls (1+ calls)
                                 collection coll
                                 predicate pred)
                           (if (= calls 1)
                               "sub/"      ; selecting a directory re-prompts inside it
                             svg-file))))
                (let ((o (mp-svg-overlay-line-at-point)))
                  (should (= calls 2))
                  (should (overlayp o))
                  (should (eq collection #'completion-file-name-table))
                  (should (functionp predicate))
                  (should (funcall predicate "sub/"))
                  (should (funcall predicate "visible.svg"))
                  (should (funcall predicate "UPPER.SVG"))
                  (should-not (funcall predicate "hidden.txt"))
                  (let ((completions (all-completions
                                      "" collection predicate)))
                    (should (cl-some (lambda (s) (string-prefix-p "sub/" s)) completions))
                    (should (cl-some (lambda (s) (string-prefix-p "visible.svg" s)) completions))
                    (should (cl-some (lambda (s) (string-prefix-p "UPPER.SVG" s)) completions))
                    (should-not (cl-some (lambda (s) (string-prefix-p "hidden.txt" s)) completions))))))))
      (delete-directory dir t)
      (delete-file svg-file))))


(ert-deftest mp-svg-overlay-line-fill-column-and-short-lines-test ()
  (let ((svg-file (make-temp-file "mp-test-fit-" nil ".svg")))
    (unwind-protect
        (progn
          (with-temp-file svg-file
            (insert "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"200\" height=\"50\" "
                    "viewBox=\"0 0 200 50\"><rect width=\"200\" height=\"50\" "
                    "fill=\"#0088cc\"/></svg>"))
          ;; SVG size parsing supports units and viewBox fallback.
          (let ((size (mp-svg-overlay-line--svg-size
                       "<svg width=\"200\" height=\"50\"></svg>")))
            (should (= (car size) 200.0))
            (should (= (cdr size) 50.0)))
          (let ((size (mp-svg-overlay-line--svg-size
                       "<svg width=\"2in\" height=\"1in\"></svg>")))
            (should (= (car size) 192.0))
            (should (= (cdr size) 96.0)))
          (let ((size (mp-svg-overlay-line--svg-size
                       "<svg viewBox=\"0 0 300 75\"></svg>")))
            (should (= (car size) 300.0))
            (should (= (cdr size) 75.0)))
          (mp-test--with-buffer "tiny\nok\nthis is a longer line of text\n\n"
            (let ((fill-column 40)
                  (mp-svg-overlay-line-file-function (lambda () svg-file))
                  (mp-svg-overlay-line-trim '(5 . 5)))
              ;; A line shorter than the trim pair still gets an overlay
              ;; covering at least one character, scaled to fill-column.
              (let* ((line-beg (line-beginning-position))
                     (line-end (line-end-position))
                     (o (mp-svg-overlay-line-at-point))
                     (cw (mp-svg-overlay-line--char-width))
                     (expected-scale (/ (* 30 cw) 200.0)))
                (should (overlayp o))
                (should (> (overlay-end o) (overlay-start o)))
                (should (<= (- (overlay-end o) (overlay-start o)) 1))
                (should (>= (overlay-start o) line-beg))
                (should (<= (overlay-end o) line-end))
                (should (< (abs (- (overlay-get o 'mp-tex-preview-scale)
                                   expected-scale))
                           1e-6)))
              ;; A two-character line with the same trim also works.
              (forward-line 1)
              (let ((o (mp-svg-overlay-line-at-point)))
                (should (overlayp o))
                (should (= (- (overlay-end o) (overlay-start o)) 1)))
              ;; The image width tracks fill-column changes (independently of
              ;; the previous overlay) while keeping aspect ratio via uniform
              ;; scale.
              (forward-line 1)
              (let* ((fill-column 60)
                     (o (mp-svg-overlay-line-at-point))
                     (cw (mp-svg-overlay-line--char-width))
                     (expected-scale (/ (* (- 60 10) cw) 200.0)))
                (should (< (abs (- (overlay-get o 'mp-tex-preview-scale)
                                   expected-scale))
                           1e-6))
                (should (= (image-property (overlay-get o 'display) :scale)
                           (overlay-get o 'mp-tex-preview-scale))))
              ;; Even an empty line does not signal "No characters left".
              (forward-line 1)
              (should (overlayp (mp-svg-overlay-line-at-point))))))
      (delete-file svg-file))))

(ert-deftest mp-svg-overlay-line-clear-commands-test ()
  (let ((svg-file (make-temp-file "mp-test-clear-" nil ".svg")))
    (unwind-protect
        (progn
          (with-temp-file svg-file
            (insert "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"100\" height=\"20\" "
                    "viewBox=\"0 0 100 20\"><rect width=\"100\" height=\"20\" "
                    "fill=\"#aa4400\"/></svg>"))
          (mp-test--with-buffer
              "TeX line $x^2$ here\nLine to overlay\nAnother overlay line\nThird line\n"
            (let ((mp-svg-overlay-line-file-function (lambda () svg-file))
                  (mp-svg-overlay-line-trim '(0 . 0)))
              (should (= (mp-tex-preview-all) 1))
              (let ((tex-overlay (car (mp-tex-preview--overlays (point-min) (point-max)))))
                ;; Overlay lines 2, 3 and 4.
                (dolist (line '(2 3 4))
                  (goto-char (point-min))
                  (forward-line (1- line))
                  (should (overlayp (mp-svg-overlay-line-at-point))))
                (should (= (length (mp-svg-overlay-line--overlays
                                    (point-min) (point-max)))
                           3))
                (should (= (length (mp-tex-preview--overlays
                                    (point-min) (point-max)))
                           4))
                ;; clear-at-point removes only the line overlay at point.
                (goto-char (point-min))
                (forward-line 1)
                (should (= (mp-svg-overlay-line-clear-at-point) 1))
                (should (= (length (mp-svg-overlay-line--overlays
                                    (point-min) (point-max)))
                           2))
                ;; Calling line clear-at-point on the TeX overlay does nothing.
                (goto-char (overlay-start tex-overlay))
                (should (= (mp-svg-overlay-line-clear-at-point) 0))
                (should (overlay-buffer tex-overlay))
                ;; clear-region removes the line overlay on line 3 only.
                (let ((b (save-excursion
                           (goto-char (point-min))
                           (forward-line 2)
                           (point)))
                      (e (save-excursion
                           (goto-char (point-min))
                           (forward-line 3)
                           (point))))
                  (should (= (mp-svg-overlay-line-clear-region b e) 1)))
                (should (= (length (mp-svg-overlay-line--overlays
                                    (point-min) (point-max)))
                           1))
                ;; clear-all removes the remaining line overlay, not TeX.
                (should (= (mp-svg-overlay-line-clear-all) 1))
                (should (= (length (mp-svg-overlay-line--overlays
                                    (point-min) (point-max)))
                           0))
                (should (overlay-buffer tex-overlay))
                (should (= (length (mp-tex-preview--overlays
                                    (point-min) (point-max)))
                           1))
                (should (= (mp-svg-overlay-line-clear-all) 0))
                ;; Existing TeX clear command still clears the TeX preview.
                (should (= (mp-tex-preview-clear-all) 1))))))
      (delete-file svg-file))))
