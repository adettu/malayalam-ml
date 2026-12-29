#lang racket

(require racket/match
         "../ast/ast.rkt"
         "../lexer/token.rkt"
         "source-location.rkt")

(provide build-primary
         build-expr
         build-binary-expr
        build-block
         build-terminated-expr
         build-definition
         build-function-body 
         build-type
         build-program)

(define current-spans (make-parameter #f))

(define (tree-span tree)
  (define spans (current-spans))
  (and spans (hash-ref spans tree #f)))

(define (located-datum stx index spans)
  (define children (syntax->list stx))
  (if children
      (let ([tree (map (lambda (child) (located-datum child index spans)) children)])
        (hash-set! spans tree (syntax->source-span stx index))
        tree)
      (syntax->datum stx)))

(define (join-spans left right)
  (and left right
       (source-span (source-span-start left) (source-span-end right))))

(define (build-primary tree)
  (match tree
    [(list 'primary-expression (? exact-integer? n))
     (integer-expr n (tree-span tree))]
    [(list 'primary-expression (? boolean? b))
     (boolean-expr b (tree-span tree))]
    [(list 'primary-expression (? string? s))
     (string-expr s (tree-span tree))]
    [(list 'primary-expression (? symbol? id))
     (identifier-expr id (tree-span tree))]
     [(list 'primary-expression (list 'expression child))
      (build-expr child)]
      [(list 'primary-expression
       (list 'function-application
             name
             (list* 'argument-list arguments)))
 (call-expr name (map build-expr arguments) (tree-span tree))]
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
     (unary-expr 'MINUS (build-expr operand) (tree-span tree))]
    [(list* 'additive-expression first remaining)
     (build-binary-expr (build-expr first) remaining (tree-span first))]
    [(list* 'multiplicative-expression first remaining)
     (build-binary-expr (build-expr first) remaining (tree-span first))]
    [(list 'comparison-expression left (list 'comparison-operator op) right)
     (binary-expr op (build-expr left) (build-expr right) (tree-span tree))]
    [_ (error 'build-expr "Unsupported expression: ~a" tree)]
    ))


;define  a helper function here to help with tht binary epxression
(define (build-binary-expr left remaining [left-span #f])
  (match remaining
    ['() left]
    [(list* operator right rest)
     (define span (join-spans left-span (tree-span right)))
     (build-binary-expr
      (binary-expr operator left (build-expr right) span)
      rest span)]
    [_ (error 'build-binary-expr
              "Invalid operator chain: ~a" remaining)]))


#|All these below were wriiten with th help of chatgpt and the help of the grammar file.I'm too lazy to write them myself.
 I will need to test these functions to see if they work correctly. 
|#
(define (build-block tree)
  (match tree
    [(list 'block child)
     (build-terminated-expr child)]
    [_ (error 'build-block "Unsupported block: ~a" tree)]))

(define (build-terminated-expr tree)
  (match tree
    [(list 'terminated-expression expr)
     (build-expr expr)]
    [(list 'terminated-expression
           condition
           (list 'conditional-suffix then-branch else-branch))
     (conditional-expr
      (build-expr condition)
      (build-block then-branch)
      (build-block else-branch)
      (tree-span tree))]
    [_ (error 'build-terminated-expr
              "Unsupported terminated expression: ~a" tree)]))


(define (build-definition tree)
  (match tree
    [(list 'definition
           (list 'value-definition name expr))
     (value-definition
      name
      (build-terminated-expr expr)
      (tree-span tree))]
      [(list 'definition
       (list 'function-definition
             name
             (list* 'parameter-list parameters)
             body))
            (function-definition
            name
            parameters
            (build-function-body body)
            (tree-span tree))]
    [(list 'definition
       (list 'type-declaration name type))
 (type-declaration name (build-type type) (tree-span tree))]
    [_ (error 'build-definition
              "Unsupported definition: ~a" tree)]))

(define (build-function-body tree)
  (match tree
    [(list 'function-body
           (and body (list 'terminated-expression children ...)))
     (build-terminated-expr body)]
    [(list 'function-body (and body (list 'block child)))
     (build-block body)]
    [_ (error 'build-function-body
              "Unsupported function body: ~a" tree)]))

(define (build-type tree)
  (match tree
    [(list 'type (and primitive (list 'primitive-type name)))
     (primitive-type name (tree-span primitive))]
    [(list 'type (and primitive (list 'primitive-type name)) 'ARROW return-type)
     (function-type
      (list (primitive-type name (tree-span primitive)))
      (build-type return-type)
      (tree-span tree))]
    [(list 'type (list* 'type-list parameter-types) 'ARROW return-type)
     (function-type
      (map build-type parameter-types)
      (build-type return-type)
      (tree-span tree))]
    [_ (error 'build-type "Unsupported type: ~a" tree)]))

; final AST builder function to build the entire program

(define (build-program tree [tokens #f])
  (cond
    [(syntax? tree)
     (unless tokens
       (error 'build-program "Syntax input requires the original lexer tokens"))
     (define spans (make-hasheq))
     (define datum (located-datum tree (build-position-index tokens) spans))
     (parameterize ([current-spans spans])
       (build-program datum))]
    [else
     (match tree
    [(list* 'program definitions)
     (program (map build-definition definitions) (tree-span tree))]
    [_ (error 'build-program "Unsupported program: ~a" tree)])]))
