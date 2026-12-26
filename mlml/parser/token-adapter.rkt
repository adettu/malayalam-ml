#lang racket
;https://docs.racket-lang.org/brag/#%28part._.Quick_start%29
(require "../lexer/token.rkt"
         (prefix-in brag: brag/support))

(provide adapt-token
         adapt-tokens)

(define (adapt-token t)
  (brag:token
   (token-kind t)
   (token-value t)))

(define (adapt-tokens tokens)
  (for/list ([t (in-list tokens)]
             #:unless (eq? (token-kind t) 'EOF))
    (adapt-token t)))