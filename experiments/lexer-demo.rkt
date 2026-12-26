#lang racket

(require parser-tools/lex
         (prefix-in : parser-tools/lex-sre))

(define my-lexer
  (lexer
   ["നിർവചനം" 'DEF]
   ["=" 'EQUALS]
   [(:+ (char-range #\0 #\9))
    (list 'INTEGER (string->number lexeme))]
   [#\space (my-lexer input-port)]
   [(eof) 'EOF]))

(define input
  (open-input-string "നിർവചനം = 10"))

(displayln (my-lexer input))
(displayln (my-lexer input))
(displayln (my-lexer input))
(displayln (my-lexer input))