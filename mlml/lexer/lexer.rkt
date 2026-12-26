#lang racket

(require parser-tools/lex
         (prefix-in : parser-tools/lex-sre)
         (prefix-in ml: "token.rkt")
         racket/file)

#|
  "This lexer is based on the one in the Racket parser-tools library, but
  modified to support Malayalam identifiers and keywords.
  It also supports indentation-based layout, similar to Python.
  The lexer produces a list of tokens, each with a kind, lexeme, value,
  and source span.
  The lexer also handles UTF-8 input, and can read from strings, bytes, or
  files." |#

(provide raw-lexer
         tokenize
         tokenize-bytes
         tokenize-file)

(define keywords
  (hash
   "നിർവചനം" 'DEF
   "ഫലനം" 'FUN
   "എങ്കിൽ" 'IF
   "അല്ലെങ്കിൽ" 'ELSE
   "ശരി" 'TRUE
   "തെറ്റ്" 'FALSE
   "പൂർണ്ണസംഖ്യ" 'INT_TYPE
   "ബൂലിയൻ" 'BOOL_TYPE
   "വാക്യം" 'STRING_TYPE))

(define-lex-abbrevs
  (digit (char-range #\0 #\9))

  (english-letter
   (:or (char-range #\a #\z)
        (char-range #\A #\Z)))

  (malayalam-character
   (char-range #\u0D00 #\u0D7F))

  (name-character
   (:or english-letter malayalam-character
        #\_ #\u200C #\u200D))

  (identifier-candidate
   (:: name-character (:* (:or name-character digit))))

  (integer-literal (:+ digit))

  (malformed-number
   (:: integer-literal
       (:or name-character #\.)
       (:* (:or name-character digit #\.))))

  (horizontal-space
   (:+ (:or #\space #\tab)))

  (line-comment
   (:: "//" (:* (char-complement (:or #\newline #\return)))))

  (string-literal
   (:: #\"
       (:* (:or (char-complement (:or #\" #\\ #\newline #\return))
                (:: #\\ (char-complement (:or #\newline #\return)))))
       #\")))

(define (malayalam-character? c)
  (<= #x0D00 (char->integer c) #x0D7F))

(define (ascii-letter? c)
  (or (char<=? #\a c #\z)
      (char<=? #\A c #\Z)))

(define (ascii-digit? c)
  (char<=? #\0 c #\9))

(define (identifier-start? c)
  (or
   (ascii-letter? c)
   (and
    (malayalam-character? c)
    (memq (char-general-category c)
          '(lu ll lt lm lo)))))

(define (identifier-continuation? c)
  (or
   (identifier-start? c)
   (ascii-digit? c)
   (char=? c #\_)
   (and
    (malayalam-character? c)
    (memq (char-general-category c)
          '(mn mc me)))))

(define (valid-identifier? text)
  (and
   (positive? (string-length text))
   (identifier-start? (string-ref text 0))
   (for/and ([c (in-string text 1)])
     (identifier-continuation? c))))

(define (join-control? c)
  (or (char=? c #\u200C)
      (char=? c #\u200D)))

(define (classify-identifier text)
  (when (for/or ([c (in-string text)]) (join-control? c))
    (error 'lexer "ZWJ and ZWNJ are not supported in identifiers: ~a" text))

  (unless (valid-identifier? text)
    (error 'lexer "Invalid identifier: ~a" text))

  (let ([normalized (string-normalize-nfc text)])
    (list
     (hash-ref keywords normalized 'IDENTIFIER)
     text
     normalized)))

(define (decode-string text)
  (define out (open-output-string))
  (define end (sub1 (string-length text)))

  (let loop ([i 1])
    (cond
      [(= i end)
       (get-output-string out)]
      [else
       (define c (string-ref text i))
       (cond
         [(char=? c #\\)
          (define escaped (string-ref text (add1 i)))
          (define decoded
            (case escaped
              [(#\") #\"]
              [(#\\) #\\]
              [(#\n) #\newline]
              [(#\t) #\tab]
              [(#\r) #\return]
              [else
               (error 'lexer "Unknown string escape: \\~a" escaped)]))
          (write-char decoded out)
          (loop (+ i 2))]
         [(or (<= (char->integer c) #x1F)
              (= (char->integer c) #x7F))
          (error 'lexer "Unescaped control character in string")]
         [else
          (write-char c out)
          (loop (add1 i))])])))

(define raw-lexer
  (lexer
   [identifier-candidate
    (classify-identifier lexeme)]

   [malformed-number
    (error 'lexer "Malformed numeric/identifier token: ~a" lexeme)]

   [integer-literal
    (list 'INTEGER lexeme (string->number lexeme 10))]

   [string-literal
    (list 'STRING lexeme (decode-string lexeme))]

   [#\"
    (error 'lexer "Unterminated string or incomplete escape")]

   [line-comment
    (list 'COMMENT lexeme #f)]

   ["->" (list 'ARROW lexeme #f)]
   ["==" (list 'EQ lexeme #f)]
   ["!=" (list 'NE lexeme #f)]
   ["<=" (list 'LE lexeme #f)]
   [">=" (list 'GE lexeme #f)]

   ["=" (list 'EQUALS lexeme #f)]
   [":" (list 'COLON lexeme #f)]
   ["," (list 'COMMA lexeme #f)]
   ["(" (list 'LPAREN lexeme #f)]
   [")" (list 'RPAREN lexeme #f)]

   ["+" (list 'PLUS lexeme #f)]
   ["-" (list 'MINUS lexeme #f)]
   ["*" (list 'STAR lexeme #f)]
   ["/" (list 'SLASH lexeme #f)]
   ["<" (list 'LT lexeme #f)]
   [">" (list 'GT lexeme #f)]

   [horizontal-space
    (list 'WHITESPACE lexeme #f)]

   ["\r\n" (list 'NEWLINE lexeme #f)]
   ["\n" (list 'NEWLINE lexeme #f)]

   [(eof) (list 'EOF "" #f)]

   [any-char
    (error 'lexer "Unexpected character: ~s" lexeme)]))

(define (advance-position position kind spelling)
  (define next-byte
    (+ (ml:source-position-byte-offset position)
       (string-utf-8-length spelling)))

  (if (eq? kind 'NEWLINE)
      (ml:source-position
       (add1 (ml:source-position-line position))
       1
       next-byte)
      (ml:source-position
       (ml:source-position-line position)
       (+ (ml:source-position-column position)
          (string-length spelling))
       next-byte)))

(define (lex-error-at position message)
  (error 'lexer "~a (line ~a, column ~a, byte ~a)"
         message
         (ml:source-position-line position)
         (ml:source-position-column position)
         (ml:source-position-byte-offset position)))

(define (tokenize text)
  (define bom?
    (and (positive? (string-length text))
         (char=? (string-ref text 0) #\uFEFF)))

  (define input
    (open-input-string (if bom? (substring text 1) text)))

  (define position
    (ml:source-position 1 1 (if bom? 3 0)))

  (define indentation-stack '(0))
  (define leading-whitespace "")
  (define code-on-line? #f)
  (define seen-code? #f)
  (define reversed-tokens '())

  (define (emit! kind spelling value start end)
    (set! reversed-tokens
          (cons (ml:token kind spelling value
                         (ml:source-span start end))
                reversed-tokens)))

  (define (emit-layout! kind at)
    (emit! kind "" #f at at))

  (define (handle-indentation! at)
    (define indentation (string-length leading-whitespace))

    (when (for/or ([c (in-string leading-whitespace)])
            (char=? c #\tab))
      (lex-error-at at "Tab in leading indentation"))

    (when (and (not seen-code?) (positive? indentation))
      (lex-error-at at "First code-bearing line must be unindented"))

    (cond
      [(> indentation (car indentation-stack))
       (set! indentation-stack
             (cons indentation indentation-stack))
       (emit-layout! 'INDENT at)]

      [(< indentation (car indentation-stack))
       (unless (member indentation indentation-stack)
         (lex-error-at at "Inconsistent indentation"))

       (let pop-levels ()
         (when (< indentation (car indentation-stack))
           (set! indentation-stack (cdr indentation-stack))
           (emit-layout! 'DEDENT at)
           (pop-levels)))])

    (set! seen-code? #t))

  (define (finish-line! spelling start end)
    (when code-on-line?
      (emit! 'NEWLINE spelling #f start end))

    (set! leading-whitespace "")
    (set! code-on-line? #f))

  (let loop ()
    (define start position)

    (match-define (list kind spelling value)
      (with-handlers ([exn:fail?
                       (lambda (e)
                         (lex-error-at start (exn-message e)))])
        (raw-lexer input)))

    (cond
      [(eq? kind 'EOF)
       (finish-line! "" position position)

       (let pop-levels ()
         (when (pair? (cdr indentation-stack))
           (set! indentation-stack (cdr indentation-stack))
           (emit-layout! 'DEDENT position)
           (pop-levels)))

       (emit-layout! 'EOF position)
       (reverse reversed-tokens)]

      [else
       (define end (advance-position start kind spelling))
       (set! position end)

       (case kind
         [(WHITESPACE)
          (unless code-on-line?
            (set! leading-whitespace
                  (string-append leading-whitespace spelling)))]
         [(COMMENT) (void)]
         [(NEWLINE) (finish-line! spelling start end)]
         [else
          (unless code-on-line?
            (handle-indentation! start)
            (set! code-on-line? #t))

          (emit! kind spelling value start end)])

       (loop)])))

(define (tokenize-bytes source)
  (define text
    (with-handlers ([exn:fail:contract?
                     (lambda (_)
                       (error 'lexer "Invalid UTF-8 input"))])
      (bytes->string/utf-8 source #f)))
  (tokenize text))

(define (tokenize-file path)
  (tokenize-bytes (file->bytes path)))
