#lang racket
(require "../lexer/token.rkt"
         "../parser/source-location.rkt"
         "../backend/source-map.rkt")
(provide (struct-out exn:fail:mlml)
         (struct-out exn:fail:mlml:localized)
         fail-mlml
         render-diagnostic
         read-source-file
         localize-lexer-error
         localize-parser-error
         localize-backend-error)

(struct exn:fail:mlml exn:fail (span) #:transparent)
(struct exn:fail:mlml:localized exn:fail:mlml (original) #:transparent)

(define (fail-mlml span fmt . args)
  (raise (exn:fail:mlml (apply format fmt args) (current-continuation-marks) span)))

(define (localized e span label)
  (exn:fail:mlml:localized label (exn-continuation-marks e) span e))

(define (exception-locations e)
  (append
   (if (exn:srclocs? e) ((exn:srclocs-accessor e) e) '())
   (if (exn:fail:syntax? e)
       (for/list ([stx (in-list (exn:fail:syntax-exprs e))])
         (srcloc (syntax-source stx) (syntax-line stx) (syntax-column stx)
                 (syntax-position stx) (syntax-span stx)))
       '())))

(define (localize-lexer-error e)
  (define msg (exn-message e))
  (define location
    (regexp-match #px"line ([0-9]+), column ([0-9]+), byte ([0-9]+)" msg))
  (define span
    (and location
         (let ([p (apply source-position (map string->number (cdr location)))])
           (source-span p p))))
  (define label
    (cond
      [(regexp-match? #px"(?i:indentation|unindented)" msg) "ഇൻഡന്റേഷൻ തെറ്റാണ്"]
      [(regexp-match? #px"(?i:unterminated string|incomplete escape)" msg) "വാക്യം അവസാനിപ്പിച്ചിട്ടില്ല"]
      [(regexp-match? #px"(?i:string escape|control character in string)" msg) "വാക്യത്തിലെ അക്ഷരക്രമം അസാധുവാണ്"]
      [(regexp-match? #px"(?i:malformed numeric)" msg) "സംഖ്യയുടെ രൂപം തെറ്റാണ്"]
      [(regexp-match? #px"(?i:invalid identifier|ZWJ|ZWNJ)" msg) "തിരിച്ചറിയൽനാമം അസാധുവാണ്"]
      [(regexp-match? #px"(?i:UTF-8)" msg) "UTF-8 അക്ഷരക്രമം അസാധുവാണ്"]
      [else "അസാധുവായ പദം അല്ലെങ്കിൽ ചിഹ്നം"]))
  (localized e span label))

(define (read-source-file path)
  (define bytes (file->bytes path))
  (with-handlers ([exn:fail:contract?
                   (lambda (e) (raise (localize-lexer-error e)))])
    (bytes->string/utf-8 bytes #f)))

(define (parser-location->span location index)
  (define offset
    (and (exact-positive-integer? (srcloc-position location))
         (sub1 (srcloc-position location))))
  (define start
    (or (and offset (hash-ref index offset #f))
        (for/first ([p (in-hash-values index)]
                    #:when (and (equal? (source-position-line p)
                                        (srcloc-line location))
                                (equal? (sub1 (source-position-column p))
                                        (srcloc-column location))))
          p)))
  (define end
    (and start
         (exact-nonnegative-integer? (srcloc-span location))
         (hash-ref index
                   (+ (source-position-byte-offset start) (srcloc-span location))
                   #f)))
  (and start (source-span start (or end start))))

(define (localize-parser-error e tokens)
  (define index (build-position-index tokens))
  (define span
    (or (for/or ([location (in-list (exception-locations e))])
          (parser-location->span location index))
        (and (regexp-match? #px"(?i:unexpected end|end of input|end of file|EOF)"
                            (exn-message e))
             (pair? tokens)
             (eq? 'EOF (token-kind (last tokens)))
             (token-span (last tokens)))))
  (localized e span "വാക്യഘടനയിൽ പിശക്"))

(define (same-generated-file? location path)
  (define source (srcloc-source location))
  (and (path-string? source)
       (equal? (simplify-path (path->complete-path source) #f)
               (simplify-path (path->complete-path path) #f))))

(define (backend-source-span e generated path)
  (define (mapped locations)
    (for/or ([location (in-list locations)]
             #:when (same-generated-file? location path))
      (generated->source-span generated location)))
  (or (mapped (exception-locations e))
      (let ([match
             (regexp-match
              (pregexp (string-append (regexp-quote (if (path? path) (path->string path) path))
                                      ":([0-9]+):([0-9]+)"))
              (exn-message e))])
        (and match
             (generated->source-span
              generated
              (srcloc path (string->number (second match))
                      (string->number (third match)) #f #f))))
      (mapped
       (for/list ([frame (in-list (continuation-mark-set->context
                                   (exn-continuation-marks e)))]
                  #:when (and (pair? frame) (srcloc? (cdr frame))))
         (cdr frame)))))

(define type-names
  (hash "Int" "പൂർണ്ണസംഖ്യ"
        "Boolean" "ബൂലിയൻ"
        "String" "വാക്യം"))

(define (type-error-label msg)
  (define pair
    (regexp-match #px"\\b(Int|Boolean|String)\\s+vs\\.?\\s+(Int|Boolean|String)\\b" msg))
  (if pair
      (format "തരങ്ങൾ തമ്മിൽ പൊരുത്തപ്പെടുന്നില്ല: ~a, ~a"
              (hash-ref type-names (second pair))
              (hash-ref type-names (third pair)))
      "തരങ്ങൾ തമ്മിൽ പൊരുത്തപ്പെടുന്നില്ല"))

(define (backend-error-label e)
  (define msg (exn-message e))
  (cond
    [(regexp-match? #px"(?i:typecheck failed|type mismatch)" msg)
     (type-error-label msg)]
    [(or (exn:fail:contract:divide-by-zero? e)
         (regexp-match? #px"(?i:division by (?:zero|0)|divide by zero|div: undefined for 0|quotient: undefined for 0|zero divisor)" msg))
     "പൂജ്യം കൊണ്ട് ഹരിക്കാൻ കഴിയില്ല"]
    [(regexp-match? #px"(?i:arity mismatch|wrong number of arguments)" msg)
     "ആർഗ്യുമെന്റുകളുടെ എണ്ണം തെറ്റാണ്"]
    [(exn:fail:syntax? e) "Shplait കോഡ് പരിശോധിക്കുമ്പോൾ പിശക്"]
    [else "പ്രോഗ്രാം പ്രവർത്തിപ്പിക്കുന്നതിൽ പിശക്"]))

(define (localize-backend-error e generated path)
  (localized e (backend-source-span e generated path) (backend-error-label e)))

(define (render-diagnostic e path #:source [source #f] #:debug [debug? #f])
  (define span (and (exn:fail:mlml? e) (exn:fail:mlml-span e)))
  (define location
    (if span
        (let ([p (source-span-start span)])
          (format "~a:~a:~a" path (source-position-line p) (source-position-column p)))
        (format "~a" path)))
  (define label
    (cond
      [(exn:fail:mlml? e) (exn-message e)]
      [(exn:fail:filesystem? e) "ഫയൽ തുറക്കാനോ വായിക്കാനോ കഴിഞ്ഞില്ല"]
      [else "പ്രോഗ്രാം പ്രവർത്തിപ്പിക്കുന്നതിൽ പിശക്"]))
  (define source-line
    (and source span
         (let ([lines (string-split source "\n" #:trim? #f)]
               [line (source-position-line (source-span-start span))])
           (and (<= 1 line (length lines))
                (string-trim (list-ref lines (sub1 line)) "\r" #:left? #f)))))
  (define original
    (cond [(exn:fail:mlml:localized? e) (exn:fail:mlml:localized-original e)]
          [(exn:fail:mlml? e) #f]
          [else e]))
  (string-append
   (format "~a: പിശക്: ~a" location label)
   (if source-line (format "\n  ~a" source-line) "")
   (if (and debug? original) (format "\n~a" (exn-message original)) "")))
