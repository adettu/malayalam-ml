#lang racket

(require racket/cmdline
         (only-in brag/support exn:fail:parsing?)
         "../ast/ast.rkt"
         (only-in "../lexer/lexer.rkt" tokenize)
         (only-in "../parser/token-adapter.rkt" adapt-tokens)
         (only-in "../parser/grammar.rkt" parse)
         (only-in "../parser/ast-builder.rkt" build-program)
         "shplait-codegen.rkt"
         "source-map.rkt"
         "../diagnostics/diagnostics.rkt"
         "../diagnostics/validate.rkt"
         "../types/monomorphic.rkt")

(provide compile-source
         compile-source/mapped)
;emit shplait code from mlml source code
(define (compile-source source #:show-values [show-values? #f])
  (generated-code-text (compile-source/mapped source #:show-values show-values?)))

(define (compile-source/mapped source #:show-values [show-values? #f])
  (define tokens
    (with-handlers ([exn:fail? (lambda (e) (raise (localize-lexer-error e)))])
      (tokenize source)))
  (define tree
    (with-handlers ([exn:fail:parsing? (lambda (e) (raise (localize-parser-error e tokens)))])
      (parse (adapt-tokens tokens))))
  (define ast
    (validate-monotypes (validate-program (build-program tree tokens))))
  (define observed
    (if show-values?
        (for/list ([definition (in-list (program-definitions ast))]
                   #:when (value-definition? definition))
          (value-definition-name definition))
        '()))
  (ast->shplait/mapped ast #:observe observed))

(module+ main
  (define show-values? #f)
  (command-line
   #:program "emit-shplait"
   #:once-each
   [("--show-values") "Print top-level value bindings in the generated program"
    (set! show-values? #t)]
   #:args (source-path)
   (display (compile-source (read-source-file source-path)
                            #:show-values show-values?))))
