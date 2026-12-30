#lang racket

(require "../lexer/token.rkt")

(provide (struct-out generated-region)
         (struct-out generated-code)
         code-cat
         code-join
         code-with-span
         generated->source-span)

(struct generated-region (start end source-span) #:transparent)
(struct generated-code (text regions) #:transparent)

(define (as-code part)
  (if (generated-code? part) part (generated-code part '())))

(define (code-cat . parts)
  (define-values (texts region-lists offset)
    (for/fold ([texts '()] [regions '()] [offset 0])
              ([part (in-list parts)])
      (define code (as-code part))
      (define text (generated-code-text code))
      (define shifted
        (for/list ([region (in-list (generated-code-regions code))])
          (generated-region (+ offset (generated-region-start region))
                            (+ offset (generated-region-end region))
                            (generated-region-source-span region))))
      (values (cons text texts)
              (cons shifted regions)
              (+ offset (string-length text)))))
  (generated-code (apply string-append (reverse texts))
                  (append* (reverse region-lists))))

(define (code-join parts separator)
  (apply code-cat (add-between parts separator)))

(define (code-with-span part span)
  (define code (as-code part))
  (define length (string-length (generated-code-text code)))
  (if (and (source-span? span) (positive? length))
      (generated-code
       (generated-code-text code)
       (append (generated-code-regions code)
               (list (generated-region 0 length span))))
      code))

(define (line-column->offset text line column)
  (and (exact-positive-integer? line)
       (exact-nonnegative-integer? column)
       (let ([length (string-length text)])
         (let loop ([offset 0] [remaining (sub1 line)])
           (cond
             [(zero? remaining)
              (define end
                (or (for/first ([i (in-range offset length)]
                                #:when (char=? (string-ref text i) #\newline))
                      i)
                    length))
              (and (<= (+ offset column) end) (+ offset column))]
             [else
              (define newline
                (for/first ([i (in-range offset length)]
                            #:when (char=? (string-ref text i) #\newline))
                  i))
              (and newline (loop (add1 newline) (sub1 remaining)))])))))

(define (generated->source-span code location)
  (define text (generated-code-text code))
  (define position
    (or (line-column->offset text (srcloc-line location) (srcloc-column location))
        (and (exact-positive-integer? (srcloc-position location))
             (sub1 (srcloc-position location)))))
  (and position
       (< position (string-length text))
       (let* ([length (srcloc-span location)]
              [end (+ position (if (exact-positive-integer? length) length 1))]
              [containing
               (filter (lambda (r)
                         (and (<= (generated-region-start r) position)
                              (< position (generated-region-end r))))
                       (generated-code-regions code))]
              [covering
               (filter (lambda (r) (<= end (generated-region-end r)))
                       containing)]
              [candidates (if (null? covering) containing covering)])
         (and (pair? candidates)
              (generated-region-source-span
               (argmin (lambda (r)
                         (- (generated-region-end r) (generated-region-start r)))
                       candidates))))))
