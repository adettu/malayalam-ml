#lang racket
;genetate shplait code from mlml AST
;used chat GPT to generate this code, but it was not very helpful. I had to fix a lot of errors and add some missing features.
(require racket/match
         "../ast/ast.rkt"
         "source-map.rkt")

(provide ast->shplait
         ast->shplait/mapped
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
  (generated-code-text (emit-type/mapped type)))

(define (emit-type/mapped type)
  (match type
    [(primitive-type 'INT_TYPE span) (code-with-span "Int" span)]
    [(primitive-type 'BOOL_TYPE span) (code-with-span "Boolean" span)]
    [(primitive-type 'STRING_TYPE span) (code-with-span "String" span)]
    [(function-type parameter-types return-type span)
     (define parameters (map emit-parameter-type parameter-types))
     (define left
       (cond
         [(null? parameters)
          (error 'emit-type "Function types require at least one parameter")]
         [(null? (cdr parameters)) (car parameters)]
         [else (code-cat "(" (code-join parameters ", ") ")")]))
     (code-with-span
      (code-cat left " -> " (emit-parameter-type return-type))
      span)]
    [_ (error 'emit-type "Unsupported type: ~a" type)]))

(define (emit-parameter-type type)
  (define rendered (emit-type/mapped type))
  (if (function-type? type)
      (code-cat "(" rendered ")")
      rendered))

(define binary-operators
  (hash 'PLUS "+" 'MINUS "-" 'STAR "*" 'SLASH "/"
        'EQ "==" 'LT "<" 'GT ">" 'LE "<=" 'GE ">="))

(define (emit-operand expr)
  (define rendered (emit-inline expr))
  (if (call-expr? expr)
      (code-with-span (code-cat "(" rendered ")") (call-expr-span expr))
      rendered))

(define (emit-inline expr)
  (match expr
    [(integer-expr n span) (code-with-span (number->string n) span)]
    [(boolean-expr b span) (code-with-span (if b "#true" "#false") span)]
    [(string-expr s span) (code-with-span (format "~s" s) span)]
    [(identifier-expr name span) (code-with-span (encode-identifier name) span)]
    [(unary-expr 'MINUS operand span)
     (code-with-span (code-cat "(0 - " (emit-operand operand) ")") span)]
    [(binary-expr 'NE left right span)
     (code-with-span
      (code-cat "(!(" (emit-operand left) " == " (emit-operand right) "))")
      span)]
    [(binary-expr operator left right span)
     (define op
       (hash-ref binary-operators operator
                 (lambda () (error 'emit-expression
                                   "Unsupported binary operator: ~a" operator))))
     (code-with-span
      (code-cat "(" (emit-operand left) " " op " " (emit-operand right) ")")
      span)]
    [(call-expr name arguments span)
     (code-with-span
      (code-cat (encode-identifier name) "("
                (code-join (map emit-inline arguments) ", ") ")")
      span)]
    [_ (error 'emit-expression "Unsupported inline expression: ~a" expr)]))

(define (indent width)
  (make-string width #\space))

(define (emit-branch expr width)
  (if (conditional-expr? expr)
      (code-cat (indent width) "|\n"
                (emit-body expr (+ width 2)))
      (code-cat (indent width) "| " (emit-inline expr))))

(define (emit-body expr width)
  (match expr
    [(conditional-expr condition consequent alternative span)
     (code-with-span
      (code-cat
       (indent width) "if " (emit-inline condition) "\n"
       (emit-branch consequent width) "\n"
       (emit-branch alternative width))
      span)]
    [_ (code-cat (indent width) (emit-inline expr))]))

(define (emit-expression expr)
  (generated-code-text (emit-body expr 0)))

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
  (if type (code-cat " :: " (emit-type/mapped type)) ""))

(define (emit-function name parameters body type span)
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
      (code-cat (encode-identifier parameter)
                (emit-annotation parameter-type))))
  (code-with-span
   (code-cat "fun " (encode-identifier name) "("
             (code-join rendered-parameters ", ") ")"
             (emit-annotation return-type) ":\n"
             (emit-body body 2))
   span))

(define (emit-definition definition declarations)
  (match definition
    [(value-definition name expr span)
     (define header
       (code-cat "def " (encode-identifier name)
                 (emit-annotation (hash-ref declarations name #f))))
     (code-with-span
      (if (conditional-expr? expr)
          (code-cat header ":\n" (emit-body expr 2))
          (code-cat header " = " (emit-inline expr)))
      span)]
    [(function-definition name parameters body span)
     (emit-function name parameters body (hash-ref declarations name #f) span)]
    [_ (error 'ast->shplait "Unsupported definition: ~a" definition)]))

(define (ast->shplait ast #:observe [observe '()])
  (generated-code-text (ast->shplait/mapped ast #:observe observe)))

(define (ast->shplait/mapped ast #:observe [observe '()])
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
  (code-cat "#lang shplait\n"
            (if (null? forms) "" (code-cat (code-join forms "\n\n") "\n"))))
