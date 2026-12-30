#lang racket

(require rackunit
         "../backend/emit-shplait.rkt"
         "../diagnostics/diagnostics.rkt"
         "../lexer/token.rkt")

(define (source . lines)
  (string-join lines "\n"))

(define (diagnostic-at? message line)
  (lambda (e)
    (and (exn:fail:mlml? e)
         (string-contains? (exn-message e) message)
         (source-span? (exn:fail:mlml-span e))
         (= line
            (source-position-line
             (source-span-start (exn:fail:mlml-span e)))))))

(module+ test
  (test-case "Identity and unused parameter require a concrete annotation"
    (for ([program (list "ഫലനം f(x) = x"
                         "ഫലനം f(x) = 1"
                         "ഫലനം f(x, y) = x + 1"
                         "ഫലനം f(g, x) = g(x)")])
      (check-exn (diagnostic-at? "തരം വ്യക്തമാക്കുക" 1)
                 (lambda () (compile-source program)))))

  (test-case "A later use must not determine the type of an earlier binding"
    (check-exn
     (diagnostic-at? "തരം വ്യക്തമാക്കുക" 2)
     (lambda ()
       (compile-source
        (source "നിർവചനം x = 10"
                "ഫലനം f(y) = y"
                "നിർവചനം result = f(x)")))))

  (test-case "Concrete annotations allow otherwise unconstrained bindings"
    (for ([program
           (list
            (source "f : പൂർണ്ണസംഖ്യ -> പൂർണ്ണസംഖ്യ"
                    "ഫലനം f(x) = x")
            (source "f : ബൂലിയൻ -> പൂർണ്ണസംഖ്യ"
                    "ഫലനം f(x) = 1")
            (source "f : (പൂർണ്ണസംഖ്യ -> പൂർണ്ണസംഖ്യ, പൂർണ്ണസംഖ്യ) -> പൂർണ്ണസംഖ്യ"
                    "ഫലനം f(g, x) = g(x)"))])
      (check-not-exn (lambda () (compile-source program)))))

  (test-case "Infer concrete higher-order types without an annotation"
    (check-not-exn
     (lambda ()
       (compile-source
        (source "ഫലനം inc(x) = x + 1"
                "ഫലനം apply(f, x) = f(x + 1) + 1"
                "നിർവചനം result = apply(inc, 3)")))))

  (test-case "Infer concrete function-valued bindings and returned functions"
    (check-not-exn
     (lambda ()
       (compile-source
        (source "ഫലനം inc(x) = x + 1"
                "നിർവചനം alias = inc"
                "ഫലനം choose(x) ="
                "    x എങ്കിൽ:"
                "        alias"
                "    അല്ലെങ്കിൽ:"
                "        inc"
                "നിർവചനം selected = choose(ശരി)"
                "നിർവചനം result = selected(3)")))))

  (test-case "A parameter shadows a concrete outer binding"
    (check-exn
     (diagnostic-at? "തരം വ്യക്തമാക്കുക" 2)
     (lambda ()
       (compile-source
        (source "നിർവചനം x = 10"
                "ഫലനം identity(x) = x")))))

  (test-case "Equality requires concrete primitive operands"
    (check-exn
     (diagnostic-at? "തരം വ്യക്തമാക്കുക" 1)
     (lambda () (compile-source "ഫലനം same(x, y) = x == y")))
    (for ([type '("പൂർണ്ണസംഖ്യ" "ബൂലിയൻ" "വാക്യം")])
      (check-not-exn
       (lambda ()
         (compile-source
          (source (format "same : (~a, ~a) -> ബൂലിയൻ" type type)
                  "ഫലനം same(x, y) = x == y"))))))

  (test-case "Function equality and inequality are rejected before emission"
    (for ([operator '("==" "!=")])
      (check-exn
       (diagnostic-at? "ഫലനങ്ങളെ താരതമ്യം ചെയ്യാൻ കഴിയില്ല" 2)
       (lambda ()
         (compile-source
          (source "ഫലനം f(x) = x + 1"
                  (format "നിർവചനം result = f ~a f" operator)))))))

  (test-case "An explicit function parameter type also restricts equality"
    (check-exn
     (diagnostic-at? "ഫലനങ്ങളെ താരതമ്യം ചെയ്യാൻ കഴിയില്ല" 2)
     (lambda ()
       (compile-source
        (source "same : (പൂർണ്ണസംഖ്യ -> പൂർണ്ണസംഖ്യ) -> ബൂലിയൻ"
                "ഫലനം same(f) = f == f")))))

  (test-case "Ordinary type failures remain delegated to Shplait"
    (for ([program (list "നിർവചനം result = 10 + ശരി"
                         "ഫലനം f(x) = x(x)"
                         (source "f : പൂർണ്ണസംഖ്യ -> പൂർണ്ണസംഖ്യ"
                                 "ഫലനം f(x) = ശരി"))])
      (check-not-exn (lambda () (compile-source program))))))
