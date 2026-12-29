#lang racket

(require racket/match
         "../ast/ast.rkt")

(provide build-primary)

(define (build-primary tree)
  (match tree
    [(list 'primary-expression (? exact-integer? n))
     (integer-expr n (#f))]
    [(list 'primary-expression (? boolean? b))
     (boolean-expr b (#f))]
    [(list 'primary-expression (? string? s))
     (string-expr s (#f))]
    [(list 'primary-expression (? symbol? id))
     (identifier-expr id (#f))]
     [_ (error 'build-primary "Unsupported primary expression: ~a" tree)]
     ))
