#lang racket
(require "../lexer/token.rkt")
(provide (struct-out exn:fail:mlml) fail-mlml render-diagnostic)
(struct exn:fail:mlml exn:fail (span) #:transparent)
(define (fail-mlml span fmt . args)
  (raise (exn:fail:mlml (apply format fmt args) (current-continuation-marks) span)))
(define (render-diagnostic e path)
  (define msg (exn-message e))
  (define span (and (exn:fail:mlml? e) (exn:fail:mlml-span e)))
  (define location
    (if span
        (let ([p (source-span-start span)])
          (format "~a:~a:~a" path (source-position-line p) (source-position-column p)))
        path))
  (define label
    (cond [(exn:fail:mlml? e) msg]
          [(regexp-match? #rx"typecheck failed|type mismatch" msg) "തരം പൊരുത്തപ്പെടുന്നില്ല"]
          [(regexp-match? #rx"division by zero|divide by zero" msg) "പൂജ്യം കൊണ്ട് ഹരിക്കാൻ കഴിയില്ല"]
          [(regexp-match? #rx"indentation" msg) "ഇൻഡന്റേഷൻ തെറ്റാണ്"]
          [(regexp-match? #rx"lexer:" msg) "അസാധുവായ പദം അല്ലെങ്കിൽ ചിഹ്നം"]
          [(exn:fail:syntax? e) "വാക്യഘടനയിൽ പിശക്"]
          [else "പ്രോഗ്രാം പ്രവർത്തിപ്പിക്കുന്നതിൽ പിശക്"]))
  (format "~a: പിശക്: ~a~a" location label
          (if (exn:fail:mlml? e) "" (format "\n~a" msg))))
