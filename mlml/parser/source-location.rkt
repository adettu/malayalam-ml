#lang racket

(require "../lexer/token.rkt")

(provide build-position-index
         syntax->source-span)

(define (build-position-index tokens)
  (define index (make-hash))
  (for ([t (in-list tokens)])
    (define span (token-span t))
    (define start (source-span-start span))
    (define end (source-span-end span))
    (hash-set! index (source-position-byte-offset start) start)
    (hash-set! index (source-position-byte-offset end) end))
  index)

(define (syntax->source-span stx index)
  (define position (syntax-position stx))
  (define length (syntax-span stx))
  (and position length
       (let* ([offset (sub1 position)]
              [start (hash-ref index offset #f)]
              [end (hash-ref index (+ offset length) #f)])
         (and start end (source-span start end)))))
