#lang racket
;genetate shplait code from mlml AST
;used chat GPT to generate this code, but it was not very helpful. I had to fix a lot of errors and add some missing features.
(require racket/match
         "../ast/ast.rkt")

(provide ast->shplait
         emit-type
         emit-expression
         encode-identifier)

(define (encode-identifier name)
  (unless (symbol? name)
    (raise-argument-error 'encode-identifier "symbol?" name))
  (string-append
   "mlml_"
   (string-join
    (for/list ([ch (in-string (symbol->string name))])
      (number->string (char->integer ch) 16))
    "_")))

(define (emit-type type)
  (match type
    [(primitive-type 'INT_TYPE _) "Int"]
    [(primitive-type 'BOOL_TYPE _) "Boolean"]
    [(primitive-type 'STRING_TYPE _) "String"]
    [(function-type parameter-types return-type _)
     (define parameters (map emit-parameter-type parameter-types))
     (define left
       (cond
         [(null? parameters)
          (error 'emit-type "Function types require at least one parameter")]
         [(null? (cdr parameters)) (car parameters)]
         [else (format "(~a)" (string-join parameters ", "))]))
     (format "~a -> ~a" left (emit-parameter-type return-type))]
    [_ (error 'emit-type "Unsupported type: ~a" type)]))

(define (emit-parameter-type type)
  (define rendered (emit-type type))
  (if (function-type? type)
      (format "(~a)" rendered)
      rendered))

(define binary-operators
  (hash 'PLUS "+" 'MINUS "-" 'STAR "*" 'SLASH "/"
        'EQ "==" 'LT "<" 'GT ">" 'LE "<=" 'GE ">="))

(define (emit-inline expr)
  (match expr
    [(integer-expr n _) (number->string n)]
    [(boolean-expr b _) (if b "#true" "#false")]
    [(string-expr s _) (format "~s" s)]
    [(identifier-expr name _) (encode-identifier name)]
    [(unary-expr 'MINUS operand _)
     (format "(0 - ~a)" (emit-inline operand))]
    [(binary-expr 'NE left right _)
     (format "(!(~a == ~a))" (emit-inline left) (emit-inline right))]
    [(binary-expr operator left right _)
     (define op
       (hash-ref binary-operators operator
                 (lambda () (error 'emit-expression
                                   "Unsupported binary operator: ~a" operator))))
     (format "(~a ~a ~a)" (emit-inline left) op (emit-inline right))]
    [(call-expr name arguments _)
     (format "~a(~a)" (encode-identifier name)
             (string-join (map emit-inline arguments) ", "))]
    [_ (error 'emit-expression "Unsupported inline expression: ~a" expr)]))

(define (indent width)
  (make-string width #\space))

(define (emit-branch expr width)
  (if (conditional-expr? expr)
      (string-append (indent width) "|\n"
                     (emit-body expr (+ width 2)))
      (string-append (indent width) "| " (emit-inline expr))))

(define (emit-body expr width)
  (match expr
    [(conditional-expr condition consequent alternative _)
     (string-append
      (indent width) "if " (emit-inline condition) "\n"
      (emit-branch consequent width) "\n"
      (emit-branch alternative width))]
    [_ (string-append (indent width) (emit-inline expr))]))

(define (emit-expression expr)
  (emit-body expr 0))

(define (collect-declarations definitions)
  (define declarations (make-hash))
  (define names (make-hash))
  (for ([definition (in-list definitions)])
    (match definition
      [(type-declaration name type _)
       (when (hash-has-key? declarations name)
         (error 'ast->shplait "Duplicate type declaration: ~a" name))
       (hash-set! declarations name type)]
      [(or (value-definition name _ _)
           (function-definition name _ _ _))
       (when (hash-has-key? names name)
         (error 'ast->shplait "Duplicate definition: ~a" name))
       (hash-set! names name #t)]
      [_ (error 'ast->shplait "Unsupported definition: ~a" definition)]))
  (for ([name (in-hash-keys declarations)])
    (unless (hash-has-key? names name)
      (error 'ast->shplait "Type declaration without a definition: ~a" name)))
  declarations)

(define (emit-annotation type)
  (if type (string-append " :: " (emit-type type)) ""))

(define (emit-function name parameters body type)
  (when (check-duplicates parameters)
    (error 'ast->shplait "Duplicate parameter in function: ~a" name))
  (define-values (parameter-types return-type)
    (cond
      [(not type) (values (map (lambda (_) #f) parameters) #f)]
      [(function-type? type)
       (define declared-parameters (function-type-parameter-types type))
       (unless (= (length parameters) (length declared-parameters))
         (error 'ast->shplait "Type declaration arity mismatch for: ~a" name))
       (values declared-parameters (function-type-return-type type))]
      [else (error 'ast->shplait "Expected a function type for: ~a" name)]))
  (define rendered-parameters
    (for/list ([parameter (in-list parameters)]
               [parameter-type (in-list parameter-types)])
      (string-append (encode-identifier parameter)
                     (emit-annotation parameter-type))))
  (format "fun ~a(~a)~a:\n~a"
          (encode-identifier name)
          (string-join rendered-parameters ", ")
          (emit-annotation return-type)
          (emit-body body 2)))

(define (emit-definition definition declarations)
  (match definition
    [(value-definition name expr _)
     (define header
       (string-append "def " (encode-identifier name)
                      (emit-annotation (hash-ref declarations name #f))))
     (if (conditional-expr? expr)
         (string-append header ":\n" (emit-body expr 2))
         (string-append header " = " (emit-inline expr)))]
    [(function-definition name parameters body _)
     (emit-function name parameters body (hash-ref declarations name #f))]
    [_ (error 'ast->shplait "Unsupported definition: ~a" definition)]))

(define (ast->shplait ast #:observe [observe '()])
  (unless (program? ast)
    (raise-argument-error 'ast->shplait "program?" ast))
  (define definitions (program-definitions ast))
  (define declarations (collect-declarations definitions))
  (define value-names
    (for/list ([definition (in-list definitions)]
               #:when (value-definition? definition))
      (value-definition-name definition)))
  (for ([name (in-list observe)])
    (unless (memq name value-names)
      (error 'ast->shplait "Cannot observe an undefined value: ~a" name)))
  (define forms
    (append
     (for/list ([definition (in-list definitions)]
                #:unless (type-declaration? definition))
       (emit-definition definition declarations))
     (for/list ([name (in-list observe)])
       (format "println(~a)" (encode-identifier name)))))
  (string-append "#lang shplait\n"
                 (if (null? forms) "" (string-append (string-join forms "\n\n") "\n"))))
