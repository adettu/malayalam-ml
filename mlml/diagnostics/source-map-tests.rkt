#lang racket

(require rackunit
         "../backend/emit-shplait.rkt"
         "../backend/source-map.rkt"
         "../lexer/lexer.rkt"
         "../lexer/token.rkt"
         "../main.rkt"
         "diagnostics.rkt")

(define (token-spans source kind)
  (for/list ([t (in-list (tokenize source))]
             #:when (eq? kind (token-kind t)))
    (token-span t)))

(define (locations-of generated text)
  (for/list ([range (in-list (regexp-match-positions*
                              (regexp (regexp-quote text))
                              (generated-code-text generated)))])
    (srcloc #f #f #f (add1 (car range)) (- (cdr range) (car range)))))

(define (as-mlml-error thunk)
  (with-handlers ([exn:fail:mlml:localized? values])
    (thunk)
    (error 'as-mlml-error "Expected localized exception")))

(module+ test
  (test-case "Generated text remains unchanged; repeated Unicode strings map separately"
    (define source "നിർവചനം ഫലം = \"മലയാളം\" == \"മലയാളം\"")
    (define generated (compile-source/mapped source))
    (define expected (token-spans source 'STRING))
    (check-equal? (generated-code-text generated) (compile-source source))
    (define locations (locations-of generated "\"മലയാളം\""))
    (check-equal? (length locations) 2)
    (check-equal? (map (lambda (loc) (generated->source-span generated loc)) locations)
                  expected)
    (define second-location (second locations))
    (define column (- (sub1 (srcloc-position second-location))
                      (string-length "#lang shplait\n")))
    (check-equal? (generated->source-span
                   generated
                   (srcloc #f 2 column #f (srcloc-span second-location)))
                  (second expected))
    (check-false (generated->source-span generated (srcloc #f 1 0 1 1))))

  (test-case "Repeated function type annotations map to their own source spans"
    (define source
      (string-append
       "f : (പൂർണ്ണസംഖ്യ, പൂർണ്ണസംഖ്യ) -> പൂർണ്ണസംഖ്യ\n"
       "ഫലനം f(x, y) = x + y"))
    (define generated (compile-source/mapped source))
    (check-equal?
     (map (lambda (loc) (generated->source-span generated loc))
          (locations-of generated "Int"))
     (token-spans source 'INT_TYPE)))

  (test-case "A binary operator maps to its enclosing expression, not its sibling"
    (define source "നിർവചനം ഫലം = 20 - 3 - 2")
    (define generated (compile-source/mapped source))
    (define minus-locations (locations-of generated " - "))
    (define integers (token-spans source 'INTEGER))
    (check-equal? (length minus-locations) 2)
    (define inner (generated->source-span generated (first minus-locations)))
    (define outer (generated->source-span generated (second minus-locations)))
    (check-equal? inner (source-span (source-span-start (first integers))
                                    (source-span-end (second integers))))
    (check-equal? outer (source-span (source-span-start (first integers))
                                    (source-span-end (third integers)))))

  (test-case "Lexical diagnostic uses original byte and column positions"
    (define prefix "നിർവചനം ഫലം = ")
    (define e (as-mlml-error (lambda () (compile-source (string-append prefix "@")))))
    (check-equal? (source-span-start (exn:fail:mlml-span e))
                  (source-position 1 (add1 (string-length prefix))
                                   (string-utf-8-length prefix)))
    (check-true (string-contains? (exn-message e) "അസാധുവായ")))

  (test-case "Indentation and parser failures have localized labels"
    (define indent-error
      (as-mlml-error (lambda () (compile-source "\tനിർവചനം x = 1"))))
    (check-true (string-contains? (exn-message indent-error) "ഇൻഡന്റേഷൻ"))
    (define parse-error
      (as-mlml-error (lambda () (compile-source "നിർവചനം x = + 1"))))
    (check-equal? (exn-message parse-error) "വാക്യഘടനയിൽ പിശക്")
    (check-true (source-span? (exn:fail:mlml-span parse-error))))

  (test-case "Backend typecheck failure maps to the actual source line"
    (define source "നിർവചനം ഫലം = 10 + \"മലയാളം\"")
    (define e (as-mlml-error (lambda () (run-source source))))
    (check-true (string-contains? (exn-message e) "പൊരുത്തപ്പെടുന്നില്ല"))
    (check-true (string-contains? (exn-message e) "പൂർണ്ണസംഖ്യ"))
    (check-true (string-contains? (exn-message e) "വാക്യം"))
    (check-true (source-span? (exn:fail:mlml-span e)))
    (check-equal? (source-position-line (source-span-start (exn:fail:mlml-span e))) 1)
    (define plain (render-diagnostic e "test.mlml" #:source source))
    (check-true (string-prefix? plain "test.mlml:1:"))
    (check-true (string-contains? plain source))
    (check-false (string-contains? plain "typecheck failed"))
    (check-true (string-contains?
                 (render-diagnostic e "test.mlml" #:debug #t)
                 "typecheck failed")))

  (test-case "Division by zero is localized"
    (define e
      (as-mlml-error (lambda () (run-source "നിർവചനം ഫലം = 10 / 0"))))
    (check-equal? (exn-message e) "പൂജ്യം കൊണ്ട് ഹരിക്കാൻ കഴിയില്ല")
    (when (exn:fail:mlml-span e)
      (check-equal? (source-position-line (source-span-start (exn:fail:mlml-span e))) 1)))

  (test-case "Invalid UTF-8 is rejected before lexing"
    (define path (make-temporary-file "mlml-invalid-~a.mlml"))
    (dynamic-wind
      void
      (lambda ()
        (call-with-output-file path #:exists 'truncate
          (lambda (out) (write-bytes (bytes 255) out)))
        (define e (as-mlml-error (lambda () (read-source-file path))))
        (check-true (string-contains? (exn-message e) "UTF-8"))
        (check-false (exn:fail:mlml-span e)))
      (lambda () (delete-file path))))

  (test-case "An exception with a generated syntax location maps to the source token"
    (define source "നിർവചനം ഫലം = 1 + \"മലയാളം\"")
    (define generated (compile-source/mapped source))
    (define target (build-path (find-system-path 'temp-dir) "generated.rhm"))
    (define loc (first (locations-of generated "\"മലയാളം\"")))
    (define stx (datum->syntax #f 'bad
                              (list target #f #f (srcloc-position loc)
                                    (srcloc-span loc))))
    (define original
      (exn:fail:syntax "typecheck failed: Int vs. String"
                       (current-continuation-marks) (list stx)))
    (define e (localize-backend-error original generated target))
    (check-equal? (exn:fail:mlml-span e) (first (token-spans source 'STRING))))

  (test-case "A location from an unrelated backend file is not mapped"
    (define generated (compile-source/mapped "നിർവചനം x = 1"))
    (define temporary (build-path (find-system-path 'temp-dir) "generated.rhm"))
    (define unrelated (build-path (find-system-path 'temp-dir) "unrelated.rhm"))
    (define syntax-with-location
      (datum->syntax #f 'x (list unrelated 2 0 15 1)))
    (define original
      (exn:fail:syntax "typecheck failed: Int vs. String"
                       (current-continuation-marks)
                       (list syntax-with-location)))
    (define e (localize-backend-error original generated temporary))
    (check-false (exn:fail:mlml-span e))
    (check-true (string-prefix? (render-diagnostic e "test.mlml") "test.mlml: പിശക്:"))))
