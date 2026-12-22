;;; -*- lexical-binding: t -*-

(use-package org-static-blog
  :ensure t
  :custom
;; This header is inserted into the <head> section of every page:
;;   (you will need to create the style sheet at
;;    ~/projects/blog/static/style.css
;;    and the favicon at
;;    ~/projects/blog/static/favicon.ico)
  (org-static-blog-page-header
   "<meta name=\"author\" content=\"Stefano Rodighiero\">
<meta name=\"referrer\" content=\"no-referrer\">
<link href=\"/css/notes.css\" rel=\"stylesheet\" type=\"text/css\" />
<script type=\"text/javascript\"
             src=\"https://cdnjs.cloudflare.com/ajax/libs/mathjax/2.7.1/MathJax.js?config=TeX-AMS-MML_HTMLorMML\">
           </script>
           <script type=\"text/x-mathjax-config\">
             MathJax.Hub.Config({tex2jax: {inlineMath: [['$','$'],['\\\\(','\\\\)']]}});
           </script>
<link rel=\"me\" href=\"https://mastodon.social/@eslr\" />")
  ;; This preamble is inserted at the beginning of the <body> of every page:
  ;;   This particular HTML creates a <div> with a simple linked headline
  (org-static-blog-page-preamble personal-website-navigation-header)

  ;; this postamble is inserted at the end of the <body> of every page:
  ;;   this particular html creates a <div> with a link to the archive page
  ;;   and a licensing stub.
  (org-static-blog-page-postamble "")

  (org-static-blog-post-preamble-text "<div class\"blog-post\">")
  (org-static-blog-post-postamble-text "</div>"))

(defvar +my-blogs+
  '((blog . ((org-static-blog-publish-title . "Stefano Rodighiero — Stream")
             (org-static-blog-publish-url . "https://stefanorodighiero.net/blog/")
             (org-static-blog-publish-directory . "~/www/stefanorodighiero.net/blog/")
             (org-static-blog-posts-directory . "~/www/stefanorodighiero.net/blog/posts/")
             (org-static-blog-drafts-directory . "~/www/stefanorodighiero.net/blog/drafts/")
             (org-static-blog-enable-tags . t)
             (org-static-blog-enable-og-tags . t)
             (org-export-with-toc . nil)
             (org-export-with-section-numbers . nil)
             (org-static-blog-use-preview . nil)
             (org-static-blog-preview-date-first-p . t)
             (org-static-blog-index-front-matter . "")))
    (linkage . ((org-static-blog-publish-title . "Stefano Rodighiero — Linkage")
                (org-static-blog-publish-url . "https://stefanorodighiero.net/linkage/")
                (org-static-blog-publish-directory . "~/www/stefanorodighiero.net/linkage/")
                (org-static-blog-posts-directory . "~/www/stefanorodighiero.net/linkage/posts/")
                (org-static-blog-drafts-directory . "~/www/stefanorodighiero.net/linkage/drafts/")
                (org-static-blog-enable-tags . t)
                (org-static-blog-enable-og-tags . t)
                (org-export-with-toc . nil)
                (org-export-with-section-numbers . nil)
                (org-static-blog-use-preview . nil)
                (org-static-blog-preview-date-first-p . t)
                (org-static-blog-index-front-matter . "")))))

(defun select-active-blog (blog-name)
  (interactive (list (intern (completing-read "Select active blog for publication: "
                                              (mapcar #'car +my-blogs+)))))
  (let ((blog-options (cdr (assoc blog-name +my-blogs+))))
    (message "Setting active blog: %s" blog-name)
    (dolist (option-name (mapcar #'car blog-options))
      (set option-name (cdr (assoc option-name blog-options))))))

(defun larsen/rsync-blog ()
  (interactive)
  (call-process "sh" nil nil nil "~/bin/rsync-blog.sh"))


;; (advice-add 'org-static-blog-publish :before (lambda (&rest _)
;;                                                (call-interactively 'select-active-blog)))

(larsen/advice-remove-all 'org-static-blog-publish)

(advice-add 'org-static-blog-publish :around
            (lambda (orig-fun &rest args)
              (call-interactively 'select-active-blog)
              (apply orig-fun args)
              (larsen/rsync-blog)))


(larsen/advice-remove-all 'org-static-blog-get-post-summary)

(advice-add 'org-static-blog-get-post-summary :override
            (lambda (post-filename)
              (concat
               "<div class=\"post-date\">"
               (format-time-string (org-static-blog-gettext 'date-format) (org-static-blog-get-date post-filename))
               "</div>"
               "<h2 class=\"post-title\">"
               "<a href=\"" (org-static-blog-get-post-url post-filename) "\">"
               (org-static-blog-get-title post-filename) "</a>"
               "</h2>\n"
               (org-static-blog-post-taglist post-filename))))

;; Redefining a function because there are no templates
;; Should probably be an advice

(defun org-static-blog-get-preview (post-filename)
  "Get title, date, tags from POST-FILENAME and get the first paragraph from the rendered HTML.
If the HTML body contains multiple paragraphs, include only the first paragraph,
and display an ellipsis.
Preamble and Postamble are excluded, too."
  (with-temp-buffer
    (insert-file-contents (org-static-blog-matching-publish-filename post-filename))
    (let ((post-title (org-static-blog-get-title post-filename))
          (post-date (org-static-blog-get-date post-filename))
          (post-taglist (org-static-blog-post-taglist post-filename))
          (post-ellipsis "")
          (preview-region (org-static-blog--preview-region)))
      (when (and preview-region (search-forward "<p>" nil t))
        (setq post-ellipsis
              (concat (when org-static-blog-preview-link-p
                        (format "<a href=\"%s\">"
                                (org-static-blog-get-post-url post-filename)))
                      org-static-blog-preview-ellipsis
                      (when org-static-blog-preview-link-p "</a>\n"))))
      ;; Put the substrings together.
      (let ((title-link
             (format "<h2 class=\"post-title\"><a href=\"%s\">%s</a></h2>"
                     (org-static-blog-get-post-url post-filename) post-title))
            (date-link
             (format-time-string (concat "<div class=\"post-date\">"
                                         (org-static-blog-gettext 'date-format)
                                         "</div>")
                                 post-date)))
        (concat
         "<div class=\"post-preview\">"
         (if org-static-blog-preview-date-first-p
             (concat date-link title-link)
           (concat title-link date-link))
         preview-region
         post-ellipsis
         (format "<div class=\"taglist\">%s</div>" post-taglist)
         "</div>")))))


;; Personalised CAPF to auto-complete posts tags
(defun larsen/blog-tags-list ()
  (split-string
   (shell-command-to-string "blog-tags")
   "\n"))

(defun larsen/blog-tags-completion-at-point ()
  (let ((bounds (bounds-of-thing-at-point 'word)))
    (when bounds
      (list (car bounds)
            (cdr bounds)
            (larsen/blog-tags-list)))))

(add-hook 'completion-at-point-functions #'larsen/blog-tags-completion-at-point)

(provide 'larsen-org-blog)
