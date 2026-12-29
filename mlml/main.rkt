#lang racket
(require racket/cmdline racket/file "backend/emit-shplait.rkt" "diagnostics/diagnostics.rkt")
(provide run-source)
(define (run-source source #:show-values [show-values? #f])
  (define generated (compile-source source #:show-values show-values?))
  (define temp (make-temporary-file "mlml-~a.rhm"))
  (dynamic-wind
    void
    (lambda ()
      (call-with-output-file temp #:exists 'truncate (lambda (out) (display generated out)))
      (parameterize ([current-namespace (make-base-namespace)])
        (dynamic-require temp #f)))
    (lambda () (delete-file temp))))
(module+ main
  (define show-values? #f)
  (define emit? #f)
  (command-line
   #:program "mlml"
   #:once-each
   [("--show-values") "Print top-level values" (set! show-values? #t)]
   [("--emit") "Emit Shplait source instead of executing" (set! emit? #t)]
   #:args (path)
   (with-handlers ([exn:fail? (lambda (e) (eprintf "~a\n" (render-diagnostic e path)) (exit 1))])
     (define source (file->string path))
     (if emit?
         (display (compile-source source #:show-values show-values?))
         (run-source source #:show-values show-values?)))))
