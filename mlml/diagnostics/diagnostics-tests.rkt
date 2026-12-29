#lang racket
(require rackunit "../backend/emit-shplait.rkt" "../main.rkt" "diagnostics.rkt")
(module+ test
  (check-exn exn:fail:mlml? (lambda () (compile-source "നിർവചനം x = y")))
  (check-exn exn:fail:mlml? (lambda () (compile-source "ഫലനം f(x) = f(x)")))
  (check-exn exn:fail:mlml? (lambda () (compile-source "നിർവചനം x = y\nനിർവചനം y = 1")))
  (check-exn exn:fail:mlml? (lambda () (compile-source "നിർവചനം x = 1\nനിർവചനം x = 2")))
  (check-exn exn:fail:mlml? (lambda () (compile-source "ഫലനം f(x) = x\nനിർവചനം y = f(1, 2)")))
  (check-exn exn:fail:mlml? (lambda () (compile-source "x : പൂർണ്ണസംഖ്യ\nനിർവചനം y = 1\nനിർവചനം x = 2")))
  (check-equal? (string-trim (with-output-to-string (lambda () (run-source "നിർവചനം x = 25" #:show-values #t)))) "25")
  (check-exn exn:fail? (lambda () (run-source "x : പൂർണ്ണസംഖ്യ\nനിർവചനം x = \"wrong\""))))
