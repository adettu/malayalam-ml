#lang racket

(require rackunit
         "../../mlml/lexer/token.rkt"
         "../../mlml/lexer/lexer.rkt")

(define input
  (open-input-string "നിർവചനം സംഖ്യ = 10"))

(check-equal?
 (raw-lexer input)
 ' (DEF "നിർവചനം" "നിർവചനം"))

(check-equal?
 (raw-lexer input)
 '(WHITESPACE " " #f))

(check-equal?
 (raw-lexer input)
 '(IDENTIFIER "സംഖ്യ" "സംഖ്യ"))

(check-equal?
 (raw-lexer input)
 '(WHITESPACE " " #f))

(check-equal?
 (raw-lexer input)
 '(EQUALS "=" #f))

(check-equal?
 (raw-lexer input)
 '(WHITESPACE " " #f))

(check-equal?
 (raw-lexer input)
 '(INTEGER "10" 10))

(check-equal?
 (raw-lexer input)
 '(EOF "" #f))

;"thank you chat gpt for helping me write these tests"`

(define (kinds text)
  (map token-kind (tokenize text)))

(define (first-token text)
  (car (tokenize text)))

(check-equal? (kinds "നിർവചനം സംഖ്യ = 10")
              '(DEF IDENTIFIER EQUALS INTEGER NEWLINE EOF))

(check-equal?
 (kinds "നിർവചനം ഫലനം എങ്കിൽ അല്ലെങ്കിൽ ശരി തെറ്റ് പൂർണ്ണസംഖ്യ ബൂലിയൻ വാക്യം")
 '(DEF FUN IF ELSE TRUE FALSE INT_TYPE BOOL_TYPE STRING_TYPE NEWLINE EOF))

(check-equal? (kinds "നിർവചനം1 def fun if Int")
              '(IDENTIFIER IDENTIFIER IDENTIFIER IDENTIFIER IDENTIFIER NEWLINE EOF))

(check-equal? (kinds "സംഖ്യ സംഖ്യ1 ഗുണനഫലം x total_1 xമൂല്യം പേര് ൻ ൾ")
              '(IDENTIFIER IDENTIFIER IDENTIFIER IDENTIFIER IDENTIFIER
                IDENTIFIER IDENTIFIER IDENTIFIER IDENTIFIER NEWLINE EOF))

(check-equal? (token-value (first-token "\u0D15\u0D4A"))
              (token-value (first-token "\u0D15\u0D46\u0D3E")))

(check-equal? (token-lexeme (first-token "\u0D15\u0D46\u0D3E"))
              "\u0D15\u0D46\u0D3E")

(check-equal? (kinds "-> == != <= >= = : , ( ) + - * / < > ::")
              '(ARROW EQ NE LE GE EQUALS COLON COMMA LPAREN RPAREN
                PLUS MINUS STAR SLASH LT GT COLON COLON NEWLINE EOF))

(check-equal? (kinds "-10")
              '(MINUS INTEGER NEWLINE EOF))
(check-equal? (token-value (first-token "0010")) 10)

(check-equal? (token-value (first-token "\"മലയാളം\"")) "മലയാളം")
(check-equal? (token-value (first-token "\"\"")) "")
(check-equal? (token-value (first-token "\"a\\n\\t\\r\\\"\\\\b\""))
              "a\n\t\r\"\\b")
(check-equal? (token-value (first-token "\"a//b\"")) "a//b")
(check-equal? (token-value (first-token "\"\u0D15\u0D46\u0D3E\""))
              "\u0D15\u0D46\u0D3E")

(check-equal? (kinds "x\t=\t10 // trailing comment")
              '(IDENTIFIER EQUALS INTEGER NEWLINE EOF))
(check-equal? (kinds "\n // comment\n\t\n\t// comment\nx\n\n")
              '(IDENTIFIER NEWLINE EOF))
(check-equal? (kinds "")
              '(EOF))
(check-equal? (kinds "\n\r\n // only comment\n")
              '(EOF))
(check-equal? (kinds "x\n")
              (kinds "x"))
(check-equal? (kinds "x\r\ny\r\n")
              '(IDENTIFIER NEWLINE IDENTIFIER NEWLINE EOF))

(check-equal?
 (kinds (string-append
         "ഫലനം പരീക്ഷ(x) =\n"
         "    x >= 0 എങ്കിൽ:\n"
         "        x\n"
         "    അല്ലെങ്കിൽ:\n"
         "        -x\n"
         "നിർവചനം ഫലം = പരീക്ഷ(-2)"))
 '(FUN IDENTIFIER LPAREN IDENTIFIER RPAREN EQUALS NEWLINE
   INDENT IDENTIFIER GE INTEGER IF COLON NEWLINE
   INDENT IDENTIFIER NEWLINE
   DEDENT ELSE COLON NEWLINE
   INDENT MINUS IDENTIFIER NEWLINE
   DEDENT DEDENT DEF IDENTIFIER EQUALS IDENTIFIER
   LPAREN MINUS INTEGER RPAREN NEWLINE EOF))

(check-equal? (kinds "x\n  y\n    z")
              '(IDENTIFIER NEWLINE INDENT IDENTIFIER NEWLINE
                INDENT IDENTIFIER NEWLINE DEDENT DEDENT EOF))

(check-equal? (kinds "x\n    y\n\t// comment\n\n    z\na")
              '(IDENTIFIER NEWLINE INDENT IDENTIFIER NEWLINE
                IDENTIFIER NEWLINE DEDENT IDENTIFIER NEWLINE EOF))

(define positions (tokenize "മ\r\nx"))
(check-equal? (token-span (list-ref positions 0))
              (source-span (source-position 1 1 0)
                           (source-position 1 2 3)))
(check-equal? (token-lexeme (list-ref positions 1)) "\r\n")
(check-equal? (token-span (list-ref positions 1))
              (source-span (source-position 1 2 3)
                           (source-position 2 1 5)))
(check-equal? (token-span (list-ref positions 2))
              (source-span (source-position 2 1 5)
                           (source-position 2 2 6)))
(check-equal? (token-span (list-ref positions 3))
              (source-span (source-position 2 2 6)
                           (source-position 2 2 6)))
(check-equal? (token-span (list-ref positions 4))
              (source-span (source-position 2 2 6)
                           (source-position 2 2 6)))

(define indentation-tokens (tokenize "x\n  y\nz"))
(check-equal? (token-span (list-ref indentation-tokens 2))
              (source-span (source-position 2 3 4)
                           (source-position 2 3 4)))
(check-equal? (token-span (list-ref indentation-tokens 5))
              (source-span (source-position 3 1 6)
                           (source-position 3 1 6)))

(define bom-tokens
  (tokenize-bytes (bytes-append (bytes #xEF #xBB #xBF) #"x")))
(check-equal? (map token-kind bom-tokens)
              '(IDENTIFIER NEWLINE EOF))
(check-equal? (token-span (car bom-tokens))
              (source-span (source-position 1 1 3)
                           (source-position 1 2 4)))

(check-exn #rx"Invalid UTF-8" (lambda () (tokenize-bytes (bytes #xFF))))
(check-exn #rx"Invalid UTF-8" (lambda () (tokenize-bytes (bytes #xC0 #xAF))))
(check-exn #rx"Malformed numeric" (lambda () (tokenize "1x")))
(check-exn #rx"Malformed numeric" (lambda () (tokenize "12.3")))
(check-exn #rx"Malformed numeric" (lambda () (tokenize "1e3")))
(check-exn #rx"Invalid identifier" (lambda () (tokenize "_x")))
(check-exn #rx"Invalid identifier" (lambda () (tokenize "\u0D3E")))
(check-exn #rx"Invalid identifier" (lambda () (tokenize "\u0D67")))
(check-exn #rx"ZWJ and ZWNJ" (lambda () (tokenize "x\u200Dy")))
(check-exn #rx"ZWJ and ZWNJ" (lambda () (tokenize "x\u200Cy")))
(check-exn #rx"Unexpected character" (lambda () (tokenize "x;")))
(check-exn #rx"Unexpected character" (lambda () (tokenize "!")))
(check-exn #rx"Unexpected character" (lambda () (tokenize "x\u00A0y")))
(check-exn #rx"Unexpected character" (lambda () (tokenize "x\uFEFFy")))
(check-exn #rx"Unexpected character" (lambda () (tokenize "x\ry")))
(check-exn #rx"Unknown string escape" (lambda () (tokenize "\"a\\q\"")))
(check-exn #rx"Unterminated string" (lambda () (tokenize "\"abc")))
(check-exn #rx"Unterminated string" (lambda () (tokenize "\"abc\\")))
(check-exn #rx"Unterminated string" (lambda () (tokenize "\"a\nb\"")))
(check-exn #rx"Unescaped control" (lambda () (tokenize "\"a\tb\"")))
(check-exn #rx"Unescaped control" (lambda () (tokenize "\"a\u007Fb\"")))
(check-exn #rx"Tab in leading indentation" (lambda () (tokenize "x\n\ty")))
(check-exn #rx"First code-bearing line" (lambda () (tokenize "  x")))
(check-exn #rx"Inconsistent indentation" (lambda () (tokenize "x\n    y\n  z")))