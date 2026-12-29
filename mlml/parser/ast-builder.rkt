#lang racket

(require racket/match
         "../ast/ast.rkt")

(provide build-primary
         build-expr)

(define (build-primary tree)
  (match tree
    [(list 'primary-expression (? exact-integer? n))
     (integer-expr n #f)]
    [(list 'primary-expression (? boolean? b))
     (boolean-expr b #f)]
    [(list 'primary-expression (? string? s))
     (string-expr s #f)]
    [(list 'primary-expression (? symbol? id))
     (identifier-expr id #f)]
     [_ (error 'build-primary "Unsupported primary expression: ~a" tree)]
     ))
; startign expressions

(define (build-expr tree)
(match tree
    [(list 'expression child)(build-expr child)]
    [(list 'comparsion-expr child)(build-expr child)]
    [(list 'additive-expr child)(build-expr child)]
    [(list 'multiplicative-expr child)(build-expr child)]
    [(list 'unary-expr child)(build-expr child)]
    [(list 'primary-expression child)(build-primary child)]
    [_ (error 'build-expr "Unsupported expression: ~a" tree)]
    ))