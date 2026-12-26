# Experimental Language Design — Malayalam-ML

**Version:** 0.1.0  
**Status:** Experimental specification

## 1. Introduction

Malayalam-ML is an experimental programming language designed using Malayalam vocabulary and mathematical notation. The goal is to make programming and computer science concepts more accessible to Malayalam speakers.

The language is implemented using Racket, with Shplait as the intended semantic and type-checking backend.

## 2. Design Objectives

- Introduce programming concepts using Malayalam terminology.
- Use simple syntax inspired by mathematical notation.
- Support Malayalam and English identifiers.
- Provide static typing and type inference.
- Reuse existing programming language infrastructure.
- Provide meaningful error messages in Malayalam.

## 3. Language Characteristics

| Characteristic | Description |
|---|---|
| Paradigm | Functional programming |
| Type system | Static |
| Type inference | Supported through Shplait |
| Value bindings | Immutable |
| Evaluation strategy | Call-by-value |
| Block structure | Indentation-based |
| Source encoding | UTF-8 |
| Implementation language | Racket |
| Backend | Shplait |
| File extension | .mlml |

## 4. Value Definitions

Values are defined using the keyword നിർവചനം.

```text
നിർവചനം സംഖ്യ = 10
നിർവചനം പേര് = "മലയാളം"
നിർവചനം ഫലം = ശരി
```

A value definition introduces a binding between an identifier and the value of an expression. Bindings cannot be reassigned in the initial version.

## 5. Primitive Types

The initial version supports three primitive types.

| Malayalam | Shplait | Description |
|---|---|---|
| പൂർണ്ണസംഖ്യ | Int | Integer |
| ബൂലിയൻ | Boolean | Boolean |
| വാക്യം | String | String |

Boolean values are represented using ശരി and തെറ്റ്.

## 6. Arithmetic Expressions

The language supports conventional mathematical operators.

```text
നിർവചനം തുക = 10 + 20
നിർവചനം വ്യത്യാസം = 20 - 10
നിർവചനം ഗുണനഫലം = 10 * 20
നിർവചനം ഹരണഫലം = 20 / 10
```

Arithmetic operators operate on integer operands.

### Operator Precedence

| Precedence | Operators |
|---|---|
| Highest | Parentheses and function applications |
| High | Unary minus |
| Medium | Multiplication and division |
| Low | Addition and subtraction |
| Lowest | Comparison operators |

Binary arithmetic operators at the same precedence level are left-associative.

## 7. Comparison Expressions

Comparison expressions evaluate to Boolean values.

| Operator | Meaning |
|---|---|
| == | Equality |
| != | Inequality |
| < | Less than |
| > | Greater than |
| <= | Less than or equal to |
| >= | Greater than or equal to |

```text
നിർവചനം ഫലം = 10 > 5
നിർവചനം തുല്യം = 10 == 10
```

Unparenthesized chained comparisons are not supported in version 0.1.

## 8. Function Definitions

Functions are defined using the keyword ഫലനം.

```text
ഫലനം വർഗം(x) = x * x

ഫലനം സങ്കലനം(x, y) =
    x + y
```

Functions consist of a name, a parameter list and an expression body.

The value of the function body becomes the result of the function. An explicit return statement is not required.

## 9. Function Applications

Functions are applied by supplying arguments inside parentheses.

```text
നിർവചനം ഫലം = വർഗം(5)
നിർവചനം തുക = സങ്കലനം(10, 20)
```

Arguments are evaluated before being passed to the function.

The number and types of arguments must correspond to the function's parameter types.

## 10. Conditional Expressions

Conditional expressions use the Malayalam keywords എങ്കിൽ and അല്ലെങ്കിൽ.

```text
ഫലനം കേവലമൂല്യം(x) =
    x >= 0 എങ്കിൽ:
        x
    അല്ലെങ്കിൽ:
        -x
```

The condition must have Boolean type. Both branches must produce values of the same type.

Conditional expressions produce values rather than acting exclusively as control-flow statements.

## 11. Type Declarations

Types may be explicitly declared separately from value definitions.

```text
സംഖ്യ : പൂർണ്ണസംഖ്യ
നിർവചനം സംഖ്യ = 10
```

The declared type must agree with the inferred type of the associated definition.

Type declarations do not independently introduce runtime values.

## 12. Function Types

Function types describe parameter types and result types.

```text
വർഗം : പൂർണ്ണസംഖ്യ -> പൂർണ്ണസംഖ്യ
ഫലനം വർഗം(x) = x * x
```

Functions with multiple parameters use a comma-separated type list.

```text
സങ്കലനം : (പൂർണ്ണസംഖ്യ, പൂർണ്ണസംഖ്യ) -> പൂർണ്ണസംഖ്യ
ഫലനം സങ്കലനം(x, y) = x + y
```

Function type arrows are right-associative.

## 13. Identifiers

Identifiers may contain Malayalam or English letters, supported Unicode combining marks, digits and underscores.

```text
സംഖ്യ
ഗുണനഫലം
സംഖ്യ1
result
total_sum
```

Identifiers cannot begin with a digit or contain reserved keywords as their complete name.

The precise lexical restrictions are defined in lexical-spec.md.

## 14. Block Structure

The language uses indentation to distinguish nested expressions and function bodies.

```text
ഫലനം വർഗം(x) =
    x * x
```

In version 0.1, each expression block contains one expression. Multiple local definitions inside a block are not supported.

## 15. Formal Grammar

The formal grammar is maintained in grammar.ebnf using Extended Backus–Naur Form.

Grammar production names are written in Malayalam, with English equivalents provided as comments.

## 16. Implementation Architecture

The implementation consists of the following components:

1. Lexer
2. Parser
3. Abstract syntax tree
4. Name resolution
5. Elaboration into Shplait
6. Shplait type checking and execution
7. Malayalam diagnostic reporting

The frontend is responsible for recognizing Malayalam syntax and preserving source locations.

The elaborator translates Malayalam-ML constructs into equivalent Shplait constructs. Shplait provides the underlying type-checking and execution infrastructure.

## 17. Error Reporting

The language aims to provide Malayalam diagnostics for:

- Invalid lexical characters
- Malformed expressions
- Invalid indentation
- Undefined identifiers
- Type mismatches
- Incorrect function arguments
- Runtime errors

Diagnostic messages should identify the relevant source location and explain the error.

## 18. Current Limitations

The initial language specification does not include:

- Mutable variables
- Floating-point numbers
- Lists and collections
- Pattern matching
- User-defined algebraic data types
- Anonymous functions
- Modules
- Explicit polymorphic type annotations

These features may be introduced in later versions.

## 19. Future Extensions

Future development may include more natural Malayalam grammatical constructions, additional data types, pattern matching, localized development tools and educational programming environments.

## 20. Related Specifications

- terminology.md
- grammar.ebnf
- lexical-spec.md
- semantics.md
- type-system.md

## 21. References

- Racket Documentation: https://docs.racket-lang.org/
- Shplait Documentation: https://docs.racket-lang.org/shplait/
- A Grammar of Malayalam — Ravi Sankar S. Nair
- Kerala SCERT Mathematics Textbooks
- Kerala SCERT Computer Science Textbooks
- Malayala Vyakaranam — University of Calicut

### Disclaimer : Most of the contetnt in this docuemnt is generated by ChatGPT and I have verified it to the best of my knowledge. I find it time consuming to write all the content manually so I used ChatGPT to generate the content and then verified it.