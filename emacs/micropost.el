;;; micropost.el --- starter wrapper for the MicroPost dynamic module -*- lexical-binding: t; -*-

;; This is a deliberately tiny starting point.  It loads the module and adds
;; one convenience function; build the real Emacs package on top of these.

(defgroup micropost nil
  "MetaPost + MicroTeX vector graphics."
  :group 'text)

(defcustom micropost-module
  (or (getenv "MICROPOST_MODULE")
      (expand-file-name "micropost-module.so"
                        (file-name-directory (or load-file-name buffer-file-name
                                                 default-directory))))
  "Path to the MicroPost dynamic module."
  :type 'file)

(unless (featurep 'micropost-module)
  (module-load (expand-file-name micropost-module)))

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

(provide 'micropost)
;;; micropost.el ends here
