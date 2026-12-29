#lang brag

;https://docs.racket-lang.org/brag/#%28part._.Quick_start%29
;trying wiht brag 

program: definition*

definition: value-definition
          | function-definition
          | type-declaration

value-definition:
    /DEF IDENTIFIER /EQUALS terminated-expression

function-definition:
    /FUN IDENTIFIER /LPAREN parameter-list /RPAREN
    /EQUALS function-body

function-body:
    terminated-expression | block

parameter-list:
    IDENTIFIER (/COMMA IDENTIFIER)*

type-declaration:
    IDENTIFIER /COLON type /NEWLINE

type:
    primitive-type (ARROW type)?
    | /LPAREN type-list /RPAREN ARROW type

primitive-type:
    INT_TYPE | BOOL_TYPE | STRING_TYPE

type-list:
    type (/COMMA type)*

function-application:
    IDENTIFIER /LPAREN argument-list /RPAREN

argument-list:
    expression (/COMMA expression)*

terminated-expression:
    expression (/NEWLINE | conditional-suffix)

expression:
    comparison-expression

conditional-suffix:
    /IF /COLON block /ELSE /COLON block

block:
    /NEWLINE /INDENT terminated-expression /DEDENT

comparison-expression:
    additive-expression
    (comparison-operator additive-expression)?

additive-expression:
    multiplicative-expression
    ((PLUS | MINUS) multiplicative-expression)*

multiplicative-expression:
    unary-expression
    ((STAR | SLASH) unary-expression)*

unary-expression:
    MINUS unary-expression | primary-expression

primary-expression:
    INTEGER
    | TRUE
    | FALSE
    | STRING
    | IDENTIFIER
    | function-application
    | /LPAREN expression /RPAREN

comparison-operator:
    EQ | NE | LT | GT | LE | GE