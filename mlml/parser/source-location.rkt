#lang racket

(require "../lexer/token.rkt")

(provide build-position-index)

(define (build-position-index tokens)
  (define index (make-hash))
  (for ([t (in-list tokens)])
    (define span (token-span t))
    (define start (source-span-start span))
    (define end (source-span-end span))
    (hash-set! index (source-position-byte-offset start) start)
    (hash-set! index (source-position-byte-offset end) end))
  index)