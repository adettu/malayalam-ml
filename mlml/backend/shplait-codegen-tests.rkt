#lang racket

(require rackunit
         racket/runtime-path
         racket/system
         "../ast/ast.rkt"
         "shplait-codegen.rkt"
         "emit-shplait.rkt")

(define-runtime-path examples "../../examples/syntax")
;mostly for testing the codegen, not the shplait compiler itself
;chatgpt thanks for theae tests
(define (int n) (integer-expr n #f))
(define (id name) (identifier-expr name #f))
(define (bin op left right) (binary-expr op left right #f))
(define (call name . arguments) (call-expr name arguments #f))
(define (val name expr) (value-definition name expr #f))
(define (fun name parameters body) (function-definition name parameters body #f))
(define (decl name type) (type-declaration name type #f))
(define (prog . definitions) (program definitions #f))

(define int-type (primitive-type 'INT_TYPE #f))
(define bool-type (primitive-type 'BOOL_TYPE #f))
(define string-type (primitive-type 'STRING_TYPE #f))

(define (run-shplait source)
  (define target (make-temporary-file "mlml-generated-~a.rhm"))
  (dynamic-wind
    void
    (lambda ()
      (call-with-output-file target
        (lambda (out) (display source out))
        #:exists 'truncate/replace)
      (define racket-exe
        (or (find-executable-path "racket")
            (error 'run-shplait "Cannot find racket")))
      (define out (open-output-string))
      (define err (open-output-string))
      (define status
        (parameterize ([current-output-port out]
                       [current-error-port err]
                       [current-input-port (open-input-string "")])
          (system*/exit-code racket-exe target)))
      (unless (zero? status)
        (error 'run-shplait "Shplait exited with status ~a:\n~a"
               status (get-output-string err)))
      (get-output-string out))
    (lambda () (delete-file target))))

(module+ test
  (test-case "Literal and identifier emission"
    (check-equal? (emit-expression (int 10)) "10")
    (check-equal? (emit-expression (boolean-expr #t #f)) "#true")
    (check-equal? (emit-expression (boolean-expr #f #f)) "#false")
    (check-equal? (emit-expression (string-expr "മലയാളം" #f))
                  "\"മലയാളം\"")
    (check-equal? (encode-identifier 'x) "mlml_78")
    (check-not-equal? (encode-identifier 'if) "if")
    (check-not-equal? (encode-identifier 'mlml_78) (encode-identifier 'x)))

  (test-case "All operators and calls"
    (for ([op '(PLUS MINUS STAR SLASH EQ LT GT LE GE)]
          [text '("+" "-" "*" "/" "==" "<" ">" "<=" ">=")])
      (check-equal? (emit-expression (bin op (int 1) (int 2)))
                    (format "(1 ~a 2)" text)))
    (check-equal? (emit-expression (bin 'NE (int 1) (int 2))) "(!(1 == 2))")
    (check-equal? (emit-expression (unary-expr 'MINUS (id 'x) #f))
                  "(0 - mlml_78)")
    (check-equal? (emit-expression (bin 'STAR (bin 'PLUS (int 1) (int 2)) (int 3)))
                  "((1 + 2) * 3)")
    (check-equal? (emit-expression (call 'f (call 'g (int 1)) (int 2)))
                  "mlml_66(mlml_67(1), 2)"))

  (test-case "Function calls grouped as operator operands"
    (define f (call 'f (int 1) (int 2)))
    (check-equal?
     (emit-expression (bin 'PLUS f (int 3)))
     "((mlml_66(1, 2)) + 3)")
    (check-equal?
     (emit-expression (bin 'STAR (int 3) f))
     "(3 * (mlml_66(1, 2)))")
    (check-equal?
     (emit-expression (unary-expr 'MINUS f #f))
     "(0 - (mlml_66(1, 2)))")
    (check-equal?
     (emit-expression (bin 'NE f f))
     "(!((mlml_66(1, 2)) == (mlml_66(1, 2))))"))

  (test-case "Primitive and function types"
    (check-equal? (emit-type int-type) "Int")
    (check-equal? (emit-type bool-type) "Boolean")
    (check-equal? (emit-type string-type) "String")
    (check-equal? (emit-type (function-type (list int-type) int-type #f))
                  "Int -> Int")
    (check-equal?
     (emit-type (function-type (list int-type int-type) bool-type #f))
     "(Int, Int) -> Boolean")
    (check-equal?
     (emit-type (function-type
                 (list (function-type (list int-type) int-type #f))
                 string-type #f))
     "(Int -> Int) -> String"))

  (test-case "Annotations are attached to definitions"
    (define ast
      (prog
       (decl 'f (function-type (list int-type int-type) int-type #f))
       (fun 'f '(x y) (bin 'PLUS (id 'x) (id 'y)))
       (decl 'r int-type)
       (val 'r (call 'f (int 10) (int 20)))))
    (check-equal?
     (ast->shplait ast #:observe '(r))
     (string-append
      "#lang shplait\n"
      "fun mlml_66(mlml_78 :: Int, mlml_79 :: Int) :: Int:\n"
      "  (mlml_78 + mlml_79)\n\n"
      "def mlml_72 :: Int = mlml_66(10, 20)\n\n"
      "println(mlml_72)\n"))
    (check-equal? (string-trim (run-shplait (ast->shplait ast #:observe '(r)))) "30"))

  (test-case "Declaration validation"
    (check-exn #rx"Duplicate type declaration"
               (lambda () (ast->shplait (prog (decl 'x int-type)
                                               (decl 'x int-type)
                                               (val 'x (int 1))))))
    (check-exn #rx"without a definition"
               (lambda () (ast->shplait (prog (decl 'x int-type)))))
    (check-exn #rx"Duplicate definition"
               (lambda () (ast->shplait (prog (val 'x (int 1))
                                               (val 'x (int 2))))))
    (check-exn #rx"arity mismatch"
               (lambda ()
                 (ast->shplait
                  (prog (decl 'f (function-type (list int-type int-type) int-type #f))
                        (fun 'f '(x) (id 'x))))))
    (check-exn #rx"Expected a function type"
               (lambda () (ast->shplait
                           (prog (decl 'f int-type) (fun 'f '(x) (id 'x)))))))

  (test-case "Nested conditionals execute"
    (define body
      (conditional-expr
       (bin 'GE (id 'x) (int 0))
       (conditional-expr (bin 'EQ (id 'x) (int 0)) (int 7) (id 'x) #f)
       (unary-expr 'MINUS (id 'x) #f)
       #f))
    (define ast
      (prog (fun 'abs '(x) body)
            (val 'a (call 'abs (int -5)))
            (val 'b (call 'abs (int 0)))
            (val 'c (call 'abs (int 8)))))
    (check-equal? (string-trim (run-shplait (ast->shplait ast #:observe '(a b c))))
                  "5\n7\n8"))

  (test-case "Shplait rejects an incompatible annotation"
    (define ast (prog (decl 'x int-type) (val 'x (string-expr "wrong" #f))))
    (check-exn #rx"typecheck failed"
               (lambda () (run-shplait (ast->shplait ast)))))

  (test-case "Unicode and equality execute"
    (define ast
      (prog (val 'പേര് (string-expr "മലയാളം" #f))
            (val 'result
                 (conditional-expr
                  (bin 'NE (id 'പേര്) (string-expr "different" #f))
                  (int 1)
                  (int 0)
                  #f))))
    (check-equal? (string-trim (run-shplait (ast->shplait ast #:observe '(result)))) "1"))

  (for ([filename '("01-bindings.mlml"
                    "02-arithmetic.mlml"
                    "03-functions.mlml"
                    "04-conditionals.mlml"
                    "05-types.mlml")])
    (test-case (format "Malayalam source through Shplait: ~a" filename)
      (define source (file->string (build-path examples filename)))
      (define generated (compile-source source))
      (check-true (string-prefix? generated "#lang shplait\n"))
      (check-equal? (string-trim (run-shplait generated)) "")
      (when (equal? filename "03-functions.mlml")
        (check-equal?
         (string-trim (run-shplait (compile-source source #:show-values #t)))
         "25")))))
