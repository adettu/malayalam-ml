#lang racket

(require (except-in parser-tools/lex token?)
         (prefix-in : parser-tools/lex-sre)
         "token.rkt")

(provide raw-lexer)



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

  (identifier-candidate
   (:: (:or english-letter
            malayalam-character)
       (:* (:or english-letter
                malayalam-character
                digit
                #\_))))

  (integer-literal (:+ digit))

  (horizontal-space
   (:+ (:or #\space #\tab))))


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

(define (classify-identifier text)
  (unless (valid-identifier? text)
    (error 'lexer "Invalid identifier: ~a" text))

  (let ([normalized (string-normalize-nfc text)])
    (list
     (hash-ref keywords normalized 'IDENTIFIER)
     text
     normalized)))


(define raw-lexer
  (lexer
   [identifier-candidate
    (classify-identifier lexeme)]

   [integer-literal
    (list 'INTEGER lexeme
          (string->number lexeme))]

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
    (error 'lexer "Unexpected character: ~a" lexeme)]))