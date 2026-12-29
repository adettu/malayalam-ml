#lang racket

(require rackunit
         racket/runtime-path
         (only-in brag/support exn:fail:parsing?)
         "../../mlml/parser/grammar.rkt"
         "../../mlml/parser/token-adapter.rkt"
         "../../mlml/lexer/lexer.rkt")

(define (parse-source source)
  (syntax->datum
   (parse (adapt-tokens (tokenize source)))))

(define valid-programs
  (list
   ""
   "നിർവചനം സംഖ്യ = 10"
   "നിർവചനം പേര് = \"മലയാളം\""
   "നിർവചനം ഫലം = ശരി"
   "നിർവചനം ഫലം = തെറ്റ്"
   "നിർവചനം തുക = 10 + 20 * 3"
   "നിർവചനം ഫലം = (10 + 20) * 3"
   "നിർവചനം സംഖ്യ = -10"
   "ഫലനം വർഗം(x) = x * x"
   "ഫലനം സങ്കലനം(x, y) = x + y"
   "നിർവചനം ഫലം = വർഗം(5)"
   "സംഖ്യ : പൂർണ്ണസംഖ്യ"
   "പേര് : വാക്യം"
   "ഫലം : ബൂലിയൻ"
   "വർഗം : പൂർണ്ണസംഖ്യ -> പൂർണ്ണസംഖ്യ"
   "സങ്കലനം : (പൂർണ്ണസംഖ്യ, പൂർണ്ണസംഖ്യ) -> പൂർണ്ണസംഖ്യ"
   "ഫലനം വർഗം(x) =\n    x * x"
   "ഫലനം കേവലമൂല്യം(x) =\n    x >= 0 എങ്കിൽ:\n        x\n    അല്ലെങ്കിൽ:\n        -x"
   "ഫലനം വർഗം(x) =\n    x * x\nനിർവചനം ഫലം = വർഗം(5)"
   "നിർവചനം ഫലം = 10\n\nനിർവചനം x = 20"))

(for ([source (in-list valid-programs)])
  (check-not-exn
   (lambda () (parse-source source))
   source))

(define invalid-programs
  (list
   "നിർവചനം = 10"
   "നിർവചനം സംഖ്യ 10"
   "നിർവചനം സംഖ്യ ="
   "നിർവചനം സംഖ്യ = 10 +"
   "നിർവചനം സംഖ്യ = (10 + 20"
   "ഫലനം വർഗം(x) : x * x"
   "ഫലനം വർഗം() = 10"
   "നിർവചനം ഫലം = വർഗം()"
   "നിർവചനം ഫലം = 1 < 2 < 3"
   "സംഖ്യ :"
   "പൂർണ്ണസംഖ്യ -> പൂർണ്ണസംഖ്യ"
   "ഫലനം f(x) =\n    x\n    x"
   "ഫലനം f(x) =\n    x > 0 എങ്കിൽ:\n        x"))

(for ([source (in-list invalid-programs)])
  (define tokens (adapt-tokens (tokenize source)))
  (check-exn
   exn:fail:parsing?
   (lambda () (parse tokens))
   source))

(define-runtime-path examples "../../examples/syntax")

(for ([path (in-directory examples)]
      #:when (equal? (path-get-extension path) #".mlml"))
  (check-not-exn
   (lambda ()
     (parse (adapt-tokens (tokenize-file path))))
   (path->string path)))