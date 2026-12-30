#lang racket

(require racket/match
         "../ast/ast.rkt"
         "../diagnostics/diagnostics.rkt")

(provide validate-monotypes)

(struct type-variable (link) #:mutable #:transparent)
(struct arrow (parameters result) #:transparent)

(define (fresh-type)
  (type-variable #f))

(define (representative type)
  (if (and (type-variable? type) (type-variable-link type))
      (let ([root (representative (type-variable-link type))])
        (set-type-variable-link! type root)
        root)
      type))

(define (occurs? variable type)
  (define root (representative type))
  (or (eq? variable root)
      (and (arrow? root)
           (or (ormap (lambda (parameter) (occurs? variable parameter))
                      (arrow-parameters root))
               (occurs? variable (arrow-result root))))))

(define (concrete-type? type)
  (define root (representative type))
  (cond
    [(type-variable? root) #f]
    [(arrow? root)
     (and (andmap concrete-type? (arrow-parameters root))
          (concrete-type? (arrow-result root)))]
    [else (memq root '(INT_TYPE BOOL_TYPE STRING_TYPE))]))

(define (freeze-type type)
  (define root (representative type))
  (if (arrow? root)
      (arrow (map freeze-type (arrow-parameters root))
             (freeze-type (arrow-result root)))
      root))

(define (annotation->type type)
  (match type
    [(primitive-type name _) name]
    [(function-type parameters result _)
     (arrow (map annotation->type parameters) (annotation->type result))]))

(define (validate-monotypes ast)
  (let/ec defer-to-backend
    (define environment (make-hasheq))
    (define pending #f)
    (define equality-operands '())

    (define (unify! left right)
      (define a (representative left))
      (define b (representative right))
      (cond
        [(eq? a b) (void)]
        [(type-variable? a)
         (when (occurs? a b) (defer-to-backend ast))
         (set-type-variable-link! a b)]
        [(type-variable? b) (unify! b a)]
        [(and (arrow? a) (arrow? b))
         (unless (= (length (arrow-parameters a))
                    (length (arrow-parameters b)))
           (defer-to-backend ast))
         (for-each unify! (arrow-parameters a) (arrow-parameters b))
         (unify! (arrow-result a) (arrow-result b))]
        [else (defer-to-backend ast)]))

    (define (infer expr scope)
      (match expr
        [(integer-expr _ _) 'INT_TYPE]
        [(boolean-expr _ _) 'BOOL_TYPE]
        [(string-expr _ _) 'STRING_TYPE]
        [(identifier-expr name _) (hash-ref scope name)]
        [(unary-expr 'MINUS operand _)
         (unify! (infer operand scope) 'INT_TYPE)
         'INT_TYPE]
        [(binary-expr operator left right span)
         (define a (infer left scope))
         (define b (infer right scope))
         (case operator
           [(EQ NE)
            (unify! a b)
            (set! equality-operands (cons (cons a span) equality-operands))
            'BOOL_TYPE]
           [(PLUS MINUS STAR SLASH LT LE GT GE)
            (unify! a 'INT_TYPE)
            (unify! b 'INT_TYPE)
            (if (memq operator '(PLUS MINUS STAR SLASH))
                'INT_TYPE
                'BOOL_TYPE)])]
        [(call-expr name arguments _)
         (define result (fresh-type))
         (define parameters
           (map (lambda (argument) (infer argument scope)) arguments))
         (unify! (hash-ref scope name) (arrow parameters result))
         result]
        [(conditional-expr condition then-branch else-branch _)
         (unify! (infer condition scope) 'BOOL_TYPE)
         (define consequent (infer then-branch scope))
         (unify! consequent (infer else-branch scope))
         consequent]))

    (define (finish-binding! name inferred span)
      (when pending
        (unify! inferred (annotation->type (type-declaration-type pending))))
      (for ([entry (in-list (reverse equality-operands))])
        (define operand (representative (car entry)))
        (when (arrow? operand)
          (fail-mlml (cdr entry)
                     "ഫലനങ്ങളെ താരതമ്യം ചെയ്യാൻ കഴിയില്ല"))
        (when (type-variable? operand)
          (fail-mlml (cdr entry)
                     "താരതമ്യത്തിനുള്ള തരം വ്യക്തമാക്കുക: ~a" name)))
      (unless (concrete-type? inferred)
        (fail-mlml span "തരം വ്യക്തമാക്കുക: ~a" name))
      (hash-set! environment name (freeze-type inferred))
      (set! pending #f)
      (set! equality-operands '()))

    (for ([definition (in-list (program-definitions ast))])
      (match definition
        [(type-declaration _ _ _) (set! pending definition)]
        [(value-definition name expression span)
         (finish-binding! name (infer expression environment) span)]
        [(function-definition name parameters body span)
         (define scope (hash-copy environment))
         (define parameter-types (map (lambda (_) (fresh-type)) parameters))
         (for ([parameter (in-list parameters)]
               [type (in-list parameter-types)])
           (hash-set! scope parameter type))
         (finish-binding! name
                          (arrow parameter-types (infer body scope))
                          span)]))
    ast))
