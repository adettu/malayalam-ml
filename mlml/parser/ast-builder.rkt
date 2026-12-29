#lang racket

(require racket/match
         "../ast/ast.rkt")

(provide build-primary
         build-expr
         build-binary-expr)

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
     [(list 'primary-expression (list 'expression child))
      (build-expr child)]
     [_ (error 'build-primary "Unsupported primary expression: ~a" tree)]
     ))
; startign expressions

(define (build-expr tree)
(match tree
    [(list 'expression child)(build-expr child)]
    [(list 'comparison-expression child)(build-expr child)]
    [(list 'unary-expression child)(build-expr child)]
    [(list 'primary-expression child)(build-primary tree)]
    [(list 'unary-expression 'MINUS operand)
     (unary-expr 'MINUS (build-expr operand) #f)]
    [(list* 'additive-expression first remaining)
     (build-binary-expr (build-expr first) remaining)]
    [(list* 'multiplicative-expression first remaining)
     (build-binary-expr (build-expr first) remaining)]
    [(list 'comparison-expression left (list 'comparison-operator op) right)
     (binary-expr op (build-expr left) (build-expr right) #f)]
    [_ (error 'build-expr "Unsupported expression: ~a" tree)]
    ))


;define  a helper function here to help with tht binary epxression
(define (build-binary-expr left remaining)
  (match remaining
    ['() left]
    [(list* operator right rest) (build-binary-expr
  (binary-expr operator left (build-expr right) #f)
  rest)]
    [_ (error 'build-binary-expr
              "Invalid operator chain: ~a" remaining)]))