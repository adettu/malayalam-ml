#lang racket

(require rackunit
         "../../mlml/lexer/token.rkt"
         "../../mlml/lexer/lexer.rkt")

(define input
  (open-input-string "നിർവചനം സംഖ്യ = 10"))

(check-equal?
 (raw-lexer input)
 ' (DEF "നിർവചനം" "നിർവചനം"))

(check-equal?
 (raw-lexer input)
 '(WHITESPACE " " #f))

(check-equal?
 (raw-lexer input)
 '(IDENTIFIER "സംഖ്യ" "സംഖ്യ"))

(check-equal?
 (raw-lexer input)
 '(WHITESPACE " " #f))

(check-equal?
 (raw-lexer input)
 '(EQUALS "=" #f))

(check-equal?
 (raw-lexer input)
 '(WHITESPACE " " #f))

(check-equal?
 (raw-lexer input)
 '(INTEGER "10" 10))

(check-equal?
 (raw-lexer input)
 '(EOF "" #f))