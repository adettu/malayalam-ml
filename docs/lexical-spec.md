# This document serves lexical specification for Malayalam-ML. It is not a complete specification, but it is a good starting point for understanding the language.

# Malayalam-ML — Lexical Specification

Version 0.1 | Normative lexer contract

## 1. Input representation

Source files use UTF-8 with extension .mlml. Reject invalid UTF-8. Accept LF and CRLF line endings; normalize CRLF to a single logical newline without losing original source positions. An optional UTF-8 BOM is allowed only at the start of the file.

Use Unicode NFC for identifier and keyword matching only. Do not normalize string contents or comments. Keep the original spelling and span alongside the normalized token value.

## 2. Token classes

| Class | Lexeme or meaning |
|---|---|
| DEF | നിർവചനം |
| FUN | ഫലനം |
| IF | എങ്കിൽ |
| ELSE | അല്ലെങ്കിൽ |
| TRUE | ശരി |
| FALSE | തെറ്റ് |
| INT_TYPE | പൂർണ്ണസംഖ്യ |
| BOOL_TYPE | ബൂലിയൻ |
| STRING_TYPE | വാക്യം |
| IDENTIFIER | User-defined name |
| INTEGER | One or more ASCII decimal digits |
| STRING | Double-quoted string literal |
| EQUALS | = |
| COLON | : |
| COMMA | , |
| LPAREN / RPAREN | ( and ) |
| ARROW | -> |
| PLUS / MINUS / STAR / SLASH | +, -, *, / |
| EQ / NE / LT / GT / LE / GE | ==, !=, <, >, <=, >= |
| NEWLINE | End of a nonblank logical line |
| INDENT / DEDENT | Increase / decrease in indentation |
| EOF | End of input |

Keyword recognition occurs after reading a whole identifier candidate and normalizing it. Thus നിർവചനം is reserved, but നിർവചനം1 is an identifier. English equivalents such as def, fun, if and Int are not reserved source keywords. They can be ordinary identifiers, but cannot substitute for Malayalam syntax.

Use longest match: recognize //, ->, ==, !=, <= and >= before their one-character prefixes. A standalone !, semicolon or other unsupported symbol is a lexical error. Two adjacent colons tokenize as two COLON tokens and are rejected by the grammar.

## 3. Identifiers

Identifier starts: ASCII A–Z or a–z; or a Unicode character in the Malayalam block (U+0D00–U+0D7F) whose General Category starts with L.

Identifier continuations: any valid start character, Malayalam-block Unicode marks (General Category Mn, Mc or Me), ASCII digits 0–9, or underscore (_).

The token must begin with a valid start. A combining mark is never a valid initial character. An underscore is allowed only after the initial letter. Both scripts, including mixed-script names, are supported; names are case-sensitive. Names are compared after NFC normalization. Modern atomic chillu letters are allowed; ZWJ and ZWNJ are not supported in identifiers in v0.1. Report a specific error rather than silently removing these controls. No transliteration or visual-confusability folding is performed.

Examples of valid identifiers: സംഖ്യ, സംഖ്യ1, ഗുണനഫലം, x, total_1, xമൂല്യം, പേര്.

Invalid starts: 1x, _x, an isolated vowel sign. A digit-prefixed name such as 1x is rejected as a malformed numeric/identifier token, not split silently into two adjacent valid tokens.

## 4. Literals

- Integer: ASCII digits 0–9; decimal interpretation; leading zeros allowed. Negative integers use a MINUS token followed by an expression, not a signed literal. A decimal point, exponent notation or Malayalam numerals are not admitted.
- Boolean: ശരി or തെറ്റ് (keyword tokens).
- String: double quotes around zero or more Unicode scalar values, excluding unescaped double quote, backslash, newline and control characters U+0000–U+001F or U+007F. Support escapes `\"`, `\\`, `\n`, `\t`, `\r` (quote, backslash, newline, tab, carriage return respectively). Reject unknown or incomplete escapes and unterminated strings. Literal // inside a string is not a comment. Preserve decoded string values exactly.

## 5. Whitespace and comments

Spaces and tabs may separate tokens on a non-indentation portion of a line. Only ordinary ASCII space counts for indentation; reject tabs in leading whitespace on a code-bearing line. Other invisible spacing characters outside strings/comments are rejected.

A line comment begins with // outside a string and ends at the physical line ending. Comments and blank/comment-only lines do not emit tokens or alter the indentation stack. Blank/comment-only lines may be skipped between annotation and definition and within blocks.

Parenthesized expressions, parameter lists and type lists must remain on a single physical line in v0.1. No implicit line continuation is available.

## 6. Indentation

Start an indentation stack containing 0. For each nonblank, non-comment physical line:

1. Count leading ASCII spaces. The first code-bearing line must be unindented.
2. If indentation equals the top of the stack, emit no layout token.
3. If indentation increases, push its count and emit INDENT.
4. If indentation decreases, repeatedly pop and emit DEDENT until the new count equals the top. If no existing level matches, report inconsistent indentation.
5. Emit the tokens for the line, then one NEWLINE, even if the file's final code-bearing line does not have a physical newline.

At EOF, pop all remaining positive indentation levels, emitting a DEDENT for each, then emit EOF. The parser determines whether an indentation increase is permitted at that position. Four spaces per level are recommended; increments need not be exactly four, but dedents must match a previous level.

Example:

```text
ഫലനം പരീക്ഷ(x) =
    x >= 0 എങ്കിൽ:
        x
    അല്ലെങ്കിൽ:
        -x
നിർവചനം ഫലം = പരീക്ഷ(-2)
```

Token outline:

```text
FUN IDENTIFIER LPAREN IDENTIFIER RPAREN EQUALS NEWLINE
INDENT IDENTIFIER GE INTEGER IF COLON NEWLINE
INDENT IDENTIFIER NEWLINE
DEDENT ELSE COLON NEWLINE
INDENT MINUS IDENTIFIER NEWLINE
DEDENT DEDENT DEF IDENTIFIER EQUALS IDENTIFIER
LPAREN MINUS INTEGER RPAREN NEWLINE EOF
```

There is no extra NEWLINE between DEDENT and ELSE (or between final DEDENT and the next definition).

## 7. Source locations

Every token includes its kind, original lexeme, normalized or decoded value when applicable, and a half-open original source span. Record 1-based line and Unicode scalar column plus 0-based UTF-8 byte offsets. Display caret positions using the original text; grapheme/display widths may differ from scalar columns for Malayalam. Synthetic layout tokens have zero-width spans at the next code-bearing token or EOF. An EOF token is always emitted for an otherwise valid token stream.

## 8. Lexer validation

At minimum test Malayalam marks and chillu names, equality of NFC-equivalent identifiers, ASCII identifiers, keyword boundaries, all operators, negative numbers, an escaped string, a comment inside a string, blank lines, CRLF, invalid UTF-8, tabs in indentation, mismatched dedent, missing final newline, empty input and nested blocks.


