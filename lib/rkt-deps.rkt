#lang racket/base
;; Prints, one per line, the `deps` and `build-deps` of every info.rkt under the
;; given directory, minus packages that live in the same tree and packages already
;; installed in any scope (raco's --skip-installed only checks the target scope, so
;; `base` from the read-only installation would abort the install). Used by rkt-deps.
(require racket/list racket/path setup/getinfo pkg/lib)

(define root (simplify-path (path->complete-path (vector-ref (current-command-line-arguments) 0))))
(define skip-dirs '(".git" "compiled" ".racket" ".direnv" "node_modules"))
;; Last path element as a string; also for directory paths ending in "/".
(define (base-name p)
  (let-values ([(_base name _dir?) (split-path p)]) (path->string name)))

(define info-dirs
  (for/list ([p (in-directory root (lambda (d) (not (member (base-name d) skip-dirs))))]
             #:when (equal? (base-name p) "info.rkt"))
    (path-only p)))

;; A dep is "name" or ("name" #:version "1.2" ...); sources like git URLs are kept as is.
(define (dep-name d) (if (pair? d) (car d) d))

;; Directories with info.rkt in this tree (multi-package repos: foo-lib/, foo-test/ ...)
(define local-names
  (map base-name info-dirs))

;; #:version requirements are not checked: an installed package counts as satisfied.
(define installed
  (append (installed-pkg-names #:scope 'installation)
          (installed-pkg-names #:scope 'user)))

(define deps
  (remove-duplicates
   (for*/list ([d info-dirs]
               [info (in-value (get-info/full d))]
               #:when info
               [key '(deps build-deps)]
               [dep (info key (lambda () '()))]
               #:unless (member (dep-name dep) local-names)
               #:unless (member (dep-name dep) installed))
     (dep-name dep))))

(for-each displayln deps)
