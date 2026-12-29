#lang racket
;https://docs.racket-lang.org/brag/#%28part._.Quick_start%29
(require "../lexer/token.rkt"
         (prefix-in brag: brag/support))

(provide adapt-token
         adapt-tokens)

; i 'm using brag:token to adapt the tokens from the lexer to the brag parser.

(define (adapt-token t)
  (define kind (token-kind t))
  (define span (token-span t))
  (define start (source-span-start span))
  (define end (source-span-end span))
  (brag:token
  kind
  (case kind
     [(INTEGER STRING ) (token-value t)]
     [(IDENTIFIER) (string->symbol (token-value t))]
     [(TRUE) #t]
     [(FALSE) #f]
     [else kind])
   #:line (source-position-line start)
   #:column (sub1 (source-position-column start))
   #:position (add1 (source-position-byte-offset start))
   #:span (- (source-position-byte-offset end)
             (source-position-byte-offset start))
  ))

(define (adapt-tokens tokens)
  (for/list ([t (in-list tokens)]
             #:unless (eq? (token-kind t) 'EOF))
    (adapt-token t)))