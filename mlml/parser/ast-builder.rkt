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
    [(list 'comparison-expression child)(build-expr child)]
    [(list 'additive-expression child)(build-expr child)]
    [(list 'multiplicative-expression child)(build-expr child)]
    [(list 'unary-expression child)(build-expr child)]
    [(list 'primary-expression child)(build-primary tree)]
    [(list 'unary-expression 'MINUS operand)
     (unary-expr 'MINUS (build-expr operand) #f)]
    [(list 'multiplicative-expression left 'STAR right)
     (binary-expr 'STAR (build-expr left) (build-expr right) #f)]
    [(list 'multiplicative-expression left 'SLASH right)
     (binary-expr 'SLASH (build-expr left) (build-expr right) #f)]
    [(list 'additive-expression left 'PLUS right)
     (binary-expr 'PLUS (build-expr left) (build-expr right) #f)]
    [(list 'additive-expression left 'MINUS right)
     (binary-expr 'MINUS (build-expr left) (build-expr right) #f)]
    [(list 'comparison-expression left (list 'comparison-operator op) right)
     (binary-expr op (build-expr left) (build-expr right) #f)]
    [_ (error 'build-expr "Unsupported expression: ~a" tree)]
    ))