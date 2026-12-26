#lang racket

(provide
 (struct-out source-position)
 (struct-out source-span)
 (struct-out token))

(struct source-position (line column byte-offset)
  #:transparent)

(struct source-span (start end)
  #:transparent)

(struct token (kind lexeme value span)
  #:transparent)