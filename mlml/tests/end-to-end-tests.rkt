#lang racket
; auto genererated by the test generator script
(require rackunit
         racket/runtime-path
         racket/system
         "../backend/emit-shplait.rkt"
         "../diagnostics/diagnostics.rkt"
         "../main.rkt")

(define-runtime-path main "../main.rkt")

(define (source . lines)
  (string-join lines "\n"))

(define (observed program)
  (string-trim
   (with-output-to-string
     (lambda () (run-source program #:show-values #t)))))

(define (cli program . options)
  (define path (make-temporary-file "mlml-e2e-~a.mlml"))
  (dynamic-wind
    void
    (lambda ()
      (call-with-output-file path #:exists 'truncate
        (lambda (out) (display program out)))
      (define out (open-output-string))
      (define err (open-output-string))
      (define status
        (parameterize ([current-output-port out]
                       [current-error-port err]
                       [current-input-port (open-input-string "")])
          (apply system*/exit-code
                 (find-executable-path "racket")
                 main
                 (append options (list path)))))
      (values status (get-output-string out) (get-output-string err)))
    (lambda () (delete-file path))))

(module+ test
  (test-case "Integer division truncates toward zero for all signs"
    (check-equal?
     (observed
      (source "നിർവചനം a = 7 / 3"
              "നിർവചനം b = -7 / 3"
              "നിർവചനം c = 7 / -3"
              "നിർവചനം d = -7 / -3"
              "നിർവചനം e = -1 / 3"))
     "2\n-2\n-2\n2\n0"))

  (test-case "Arbitrary-precision arithmetic and left associativity"
    (check-equal?
     (observed
      (source "നിർവചനം a = 20 - 3 - 2"
              "നിർവചനം b = 48 / 4 / 3"
              "നിർവചനം c = -(2 + 3) * 4"
              "നിർവചനം d = 1000000000000000000000000 * 1000000000000000000000000"))
     (format "15\n4\n-20\n~a" (expt 10 48))))

  (test-case "Both branches are lazy"
    (check-equal?
     (observed
      (source "ഫലനം choose(x) ="
              "    x എങ്കിൽ:"
              "        7"
              "    അല്ലെങ്കിൽ:"
              "        1 / 0"
              "ഫലനം other(x) ="
              "    x എങ്കിൽ:"
              "        1 / 0"
              "    അല്ലെങ്കിൽ:"
              "        8"
              "നിർവചനം a = choose(ശരി)"
              "നിർവചനം b = other(തെറ്റ്)"))
     "7\n8"))

  (test-case "Nested conditionals from source"
    (check-equal?
     (observed
      (source "ഫലനം f(x) ="
              "    x >= 0 എങ്കിൽ:"
              "        x == 0 എങ്കിൽ:"
              "            7"
              "        അല്ലെങ്കിൽ:"
              "            x"
              "    അല്ലെങ്കിൽ:"
              "        -x"
              "നിർവചനം a = f(0)"
              "നിർവചനം b = f(-5)"
              "നിർവചനം c = f(8)"))
     "7\n5\n8"))

  (test-case "Higher-order parameters and returned functions"
    (check-equal?
     (observed
      (source "ഫലനം inc(x) = x + 1"
              "ഫലനം dec(x) = x - 1"
              "ഫലനം select(flag) ="
              "    flag എങ്കിൽ:"
              "        inc"
              "    അല്ലെങ്കിൽ:"
              "        dec"
              "apply : (പൂർണ്ണസംഖ്യ -> പൂർണ്ണസംഖ്യ, പൂർണ്ണസംഖ്യ) -> പൂർണ്ണസംഖ്യ"
              "ഫലനം apply(f, x) = f(x)"
              "നിർവചനം a = apply(select(ശരി), 5)"
              "നിർവചനം b = apply(select(തെറ്റ്), 5)"))
     "6\n4"))

  (test-case "Higher-order inference and parameter shadowing"
    (check-equal?
     (observed
      (source "നിർവചനം x = 100"
              "ഫലനം inc(x) = x + 1"
              "ഫലനം apply(f, x) = f(x + 1) + 1"
              "നിർവചനം result = apply(inc, 3) + x"))
     "100\n106"))

  (test-case "Primitive equality and inequality"
    (check-equal?
     (observed
      (source "ഫലനം number(x) ="
              "    x != 2 എങ്കിൽ:"
              "        1"
              "    അല്ലെങ്കിൽ:"
              "        0"
              "ഫലനം boolean(x) ="
              "    x == ശരി എങ്കിൽ:"
              "        1"
              "    അല്ലെങ്കിൽ:"
              "        0"
              "ഫലനം string(x) ="
              "    x == \"മലയാളം\\n\\\"x\\\"\" എങ്കിൽ:"
              "        1"
              "    അല്ലെങ്കിൽ:"
              "        0"
              "നിർവചനം a = number(3)"
              "നിർവചനം b = number(2)"
              "നിർവചനം c = boolean(ശരി)"
              "നിർവചനം d = boolean(തെറ്റ്)"
              "നിർവചനം e = string(\"മലയാളം\\n\\\"x\\\"\")"
              "നിർവചനം f = string(\"മലയാളം\")"))
     "1\n0\n1\n0\n1\n0"))

  (test-case "NFC identifier equality"
    (check-equal?
     (observed
      (source "നിർവചനം ക\u0D4A = 42"
              "നിർവചനം result = ക\u0D46\u0D3E"))
     "42\n42"))

  (test-case "Backend rejects incompatible argument and branch types"
    (for ([program
           (list
            (source "ഫലനം f(x) = x + 1"
                    "നിർവചനം a = f(ശരി)")
            (source "ഫലനം f(x) ="
                    "    x >= 0 എങ്കിൽ:"
                    "        1"
                    "    അല്ലെങ്കിൽ:"
                    "        തെറ്റ്")
            "നിർവചനം a = 1 == ശരി"
            (source "നിർവചനം a = 12"
                    "നിർവചനം b = a(1)"))])
      (check-exn exn:fail:mlml? (lambda () (run-source program)))))

  (test-case "Scope and annotation restrictions"
    (for ([program
           (list
            "ഫലനം f(x, x) = x"
            "x : പൂർണ്ണസംഖ്യ"
            (source "f : പൂർണ്ണസംഖ്യ" "ഫലനം f(x) = x + 1")
            (source "f : (പൂർണ്ണസംഖ്യ, പൂർണ്ണസംഖ്യ) -> പൂർണ്ണസംഖ്യ"
                    "ഫലനം f(x) = x + 1")
            (source "നിർവചനം x = 1"
                    "x : പൂർണ്ണസംഖ്യ"
                    "നിർവചനം x = 2"))])
      (check-exn exn:fail:mlml? (lambda () (compile-source program)))))

  (test-case "CLI runs silently by default and can show values"
    (define program "നിർവചനം ഫലം = 5 * 5")
    (define-values (status out err) (cli program))
    (check-equal? (list status out err) '(0 "" ""))
    (define-values (shown-status shown-out shown-err)
      (cli program "--show-values"))
    (check-equal? (list shown-status (string-trim shown-out) shown-err)
                  '(0 "25" "")))

  (test-case "CLI emits Shplait and returns nonzero on a type error"
    (define-values (status out err)
      (cli "നിർവചനം x = 10" "--emit"))
    (check-equal? status 0)
    (check-equal? err "")
    (check-true (string-prefix? out "#lang shplait\n"))
    (define-values (bad-status bad-out bad-err)
      (cli "നിർവചനം ഫലം = 10 + \"മലയാളം\""))
    (check-not-equal? bad-status 0)
    (check-equal? bad-out "")
    (check-true (string-contains? bad-err "പിശക്"))
    (check-true (string-contains? bad-err "പൊരുത്തപ്പെടുന്നില്ല"))
    (check-false (string-contains? bad-err "typecheck failed"))))

(module+ restricted-core
  (test-case "Unconstrained bindings must be rejected at their declaration"
    (check-exn exn:fail:mlml?
               (lambda () (run-source "ഫലനം f(x) = x")))
    (check-exn exn:fail:mlml?
               (lambda ()
                 (run-source
                  (source "ഫലനം f(x) = x"
                          "നിർവചനം result = f(1)"))))
    (check-exn exn:fail:mlml?
               (lambda () (run-source "ഫലനം f(x) = 1"))))

  (test-case "A concrete annotation resolves an otherwise unconstrained binding"
    (check-equal?
     (observed
      (source "f : പൂർണ്ണസംഖ്യ -> പൂർണ്ണസംഖ്യ"
              "ഫലനം f(x) = x"
              "നിർവചനം result = f(42)"))
     "42"))

  (test-case "Function equality and inequality must be rejected"
    (for ([operator '("==" "!=")])
      (check-exn exn:fail:mlml?
                 (lambda ()
                   (run-source
                    (source "ഫലനം f(x) = x + 1"
                            (format "നിർവചനം result = f ~a f" operator))))))))
