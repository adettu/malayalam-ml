#lang racket

(require rackunit
         racket/runtime-path
         "grammar.rkt"
         "token-adapter.rkt"
         "ast-builder.rkt"
         "source-location.rkt"
         "../lexer/lexer.rkt"
         "../lexer/token.rkt"
         "../ast/ast.rkt")

(define-runtime-path examples "../../examples/syntax")

(define (parse-source source)
  (define tokens (tokenize source))
  (values (parse (adapt-tokens tokens)) tokens))

(define (located source)
  (define-values (tree tokens) (parse-source source))
  (build-program tree tokens))

(define (plain source)
  (define-values (tree tokens) (parse-source source))
  (build-program (syntax->datum tree)))

(define (first-expr p)
  (value-definition-expression (first (program-definitions p))))

(module+ test
  (define source "നിർവചനം സംഖ്യ = 10")
  (define p (located source))
  (check-equal? (first-expr p)
                (integer-expr 10 (source-span (source-position 1 17 40)
                                              (source-position 1 19 42))))
  (check-equal? (first-expr (plain source)) (integer-expr 10 #f))
  (check-true (source-span? (program-span p)))
  (define chain (first-expr (located "നിർവചനം x = 1 + 2 + 3")))
  (check-equal? (binary-expr-operator chain) 'PLUS)
  (check-equal? (binary-expr-operator (binary-expr-left chain)) 'PLUS)
  (check-equal? (source-span-end (binary-expr-span (binary-expr-left chain)))
                (source-span-end (integer-expr-span (binary-expr-right (binary-expr-left chain)))))
  (define call (first-expr (located "നിർവചനം x = f(1, 2)")))
  (check-equal? (call-expr-name call) 'f)
  (check-equal? (map integer-expr-value (call-expr-arguments call)) '(1 2))
  (check-true (source-span? (call-expr-span call)))
  (for ([name '("01-bindings.mlml" "02-arithmetic.mlml" "03-functions.mlml"
                "04-conditionals.mlml" "05-types.mlml")]
        [count '(4 2 3 1 10)])
    (define source (file->string (build-path examples name)))
    (define p (located source))
    (check-equal? (length (program-definitions p)) count)
    (check-equal? (length (program-definitions (plain source))) count)
    (check-true (source-span? (program-span p))))
  (define conditional
    (function-definition-body
     (first (program-definitions
             (located (file->string (build-path examples "04-conditionals.mlml")))))))
  (check-true (conditional-expr? conditional))
  (check-true (source-span? (conditional-expr-span conditional)))
  (check-true (source-span? (unary-expr-span (conditional-expr-else conditional))))
  (define types (program-definitions
                 (located (file->string (build-path examples "05-types.mlml")))))
  (define ft (type-declaration-type (list-ref types 8)))
  (check-equal? (length (function-type-parameter-types ft)) 2)
  (check-true (andmap source-span? (map primitive-type-span (function-type-parameter-types ft))))
  (check-true (source-span? (function-type-span ft))))
