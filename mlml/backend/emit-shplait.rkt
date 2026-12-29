#lang racket

(require racket/cmdline
         "../ast/ast.rkt"
         (only-in "../lexer/lexer.rkt" tokenize)
         (only-in "../parser/token-adapter.rkt" adapt-tokens)
         (only-in "../parser/grammar.rkt" parse)
         (only-in "../parser/ast-builder.rkt" build-program)
         "shplait-codegen.rkt"
         "../diagnostics/validate.rkt")

(provide compile-source)
;emit shplait code from mlml source code
(define (compile-source source #:show-values [show-values? #f])
  (define tokens (tokenize source))
  (define ast (validate-program (build-program (parse (adapt-tokens tokens)) tokens)))
  (define observed
    (if show-values?
        (for/list ([definition (in-list (program-definitions ast))]
                   #:when (value-definition? definition))
          (value-definition-name definition))
        '()))
  (ast->shplait ast #:observe observed))

(module+ main
  (define show-values? #f)
  (command-line
   #:program "emit-shplait"
   #:once-each
   [("--show-values") "Print top-level value bindings in the generated program"
    (set! show-values? #t)]
   #:args (source-path)
   (display (compile-source (file->string source-path)
                            #:show-values show-values?))))
