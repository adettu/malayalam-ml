#lang racket
(require racket/cmdline racket/file
         "backend/emit-shplait.rkt"
         "backend/source-map.rkt"
         "diagnostics/diagnostics.rkt")
(provide run-source)
(define (run-source source #:show-values [show-values? #f])
  (define generated (compile-source/mapped source #:show-values show-values?))
  (define temp (make-temporary-file "mlml-~a.rhm"))
  (dynamic-wind
    void
    (lambda ()
      (call-with-output-file temp #:exists 'truncate
        (lambda (out) (display (generated-code-text generated) out)))
      (with-handlers ([exn:fail? (lambda (e) (raise (localize-backend-error e generated temp)))])
        (parameterize ([current-namespace (make-base-namespace)])
          (dynamic-require temp #f))))
    (lambda () (delete-file temp))))
(module+ main
  (define show-values? #f)
  (define emit? #f)
  (define debug? #f)
  (command-line
   #:program "mlml"
   #:once-each
   [("--show-values") "Print top-level values" (set! show-values? #t)]
   [("--emit") "Emit Shplait source instead of executing" (set! emit? #t)]
   [("--debug") "Include the original error message" (set! debug? #t)]
   #:args (path)
   (define source #f)
   (with-handlers
       ([exn:fail?
         (lambda (e)
           (eprintf "~a\n" (render-diagnostic e path #:source source #:debug debug?))
           (exit 1))])
     (set! source (read-source-file path))
     (if emit?
         (display (compile-source source #:show-values show-values?))
         (run-source source #:show-values show-values?)))))
