# **This is an attempt to create (maybe define) a Meta Language in Malayalam.**


## **Inspired by Shriram Krishnamoorthy's TaML.**

I do not claim to invent anything new or reinvent the wheel. My idea is for this to be a fun project to learn type systems as well as Racket. Of course, I would be using LLMs to make the code and project, so I don't fully claim this is hand-coded from scratch, but my honest efforts will be in redefining the semantics, structure, and mostly grammar. Thank you!


## What is this project about?
- I'm trying to make a Malayalam version of ML, which is a functional programming language. The idea is to make it easier for people who are more comfortable with Malayalam to learn programming and functional programming concepts.
- Most of the docs and examples will be in Malayalam, but I will try to provide English translations as well.
- I'm not claiming that every bit of code is written by me as I will be using LLMs(mostly co-pilot auto complete) to help me write code and documentation, but I will try to make sure that the code is correct and works as intended.
- This is my attemp to apply my compiler and programming language knowledge to create a new programming language that is more accessible to people who speak Malayalam.
- I'm not sure if this will be a successful project, but I will try my best to make it work. I will also try to make it fun and interesting for people who are interested in programming languages and compilers.


## **Why Malayalam?**
- Malayalam is my native language and I want to make programming more accessible to people who speak Malayalam
- I want to make programming more fun and interesting for people who speak Malayalam
- I believe that having a programming language(or any other tool) in one's native language can make it easier to learn and use.


## Current Status

Malayalam-ML v0.1 is a statically typed, sequential, nonrecursive functional language implemented using Racket, Brag and Shplait. The lexer, parser, AST builder, source mapping, restricted-core type validation, Shplait code generator and Malayalam diagnostics have been implemented.

Release preparation is in progress. The v0.1 grammar and lexical specification remain frozen.

## Quick start

Install [Racket](https://racket-lang.org/) (version 9.3 CS is the development and CI target). From the root of this repository:

```sh
raco pkg install --auto --link --name malayalam-ml "$(pwd -P)"
raco mlml --show-values examples/syntax/03-functions.mlml
```

Expected output:

```text
25
```

The package installer resolves Brag, parser-tools and Shplait dependencies. The linked installation uses your existing checkout; it is not yet a package-catalog installation.

If you prefer not to install Malayalam-ML as a package, install its dependencies and execute the entry point from the repository root:

```sh
raco pkg install --auto --skip-installed parser-tools-lib brag-lib shplait
racket mlml/main.rkt --show-values examples/syntax/03-functions.mlml
```

### A small program

Save this as `square.mlml` in UTF-8:

```text
ഫലനം വർഗം(x) = x * x

നിർവചനം ഫലം = വർഗം(5)
```

```sh
raco mlml --show-values square.mlml
```

### Command-line options

| Command | Behavior |
| --- | --- |
| `raco mlml file.mlml` | Type-check and execute the program; no automatic printing |
| `raco mlml --show-values file.mlml` | Execute and print top-level value bindings |
| `raco mlml --emit file.mlml` | Emit Shplait source without executing it |
| `raco mlml --debug file.mlml` | Include original backend diagnostics when available |

For emission followed by explicit backend execution:

```sh
raco mlml --emit --show-values square.mlml > square.rhm
racket square.rhm
```

Emission alone is not a complete type check; ordinary type errors are checked by Shplait before execution.

### Language scope

v0.1 supports integer, Boolean and string values, immutable bindings, arithmetic, comparison, conditionals, named functions, higher-order functions and concrete type annotations. Underconstrained bindings must be annotated. Recursion, forward references, polymorphic bindings and zero-argument functions are outside this release.

### Malayalam input and display

- Save source files as UTF-8 with the `.mlml` extension.
- Use a Malayalam keyboard layout or transliteration input method provided by your operating system.
- Use an editor and terminal with Malayalam font fallback and Unicode text shaping, such as a system Malayalam font or Noto Sans Malayalam.
- Use spaces for indentation. Semicolons are not supported.
- Identifiers may be Malayalam or English. Keywords must use the specified Malayalam spellings. NFC-equivalent identifiers compare equally, but ZWJ/ZWNJ identifiers are not supported.
- Diagnostic columns count Unicode scalar values, not visual grapheme widths; displayed character positions can differ in Malayalam.
- Dedicated syntax highlighting, input assistance and editor integration are not part of v0.1.

### Testing

```sh
raco test tests/lexer/lexer-test.rkt tests/parser/parser-test.rkt
raco test -x mlml/
raco test -s restricted-core mlml/tests/end-to-end-tests.rkt
```

Expected test counts for the current source: 103 lexer/parser tests, 84 compiler regression tests and 3 restricted-core tests.

### Specifications

- [Language design](docs/language-design.md)
- [Grammar](docs/grammar.ebnf)
- [Lexical specification](docs/lexical-spec.md)
- [Type system](docs/type-system.md)
- [Semantics and Shplait elaboration](docs/semantics.md)
- [Terminology](docs/terminology.md)
- [Example programs](examples/syntax/)

To uninstall the linked package, run `raco pkg remove malayalam-ml`.

## Future Plans

My initial goal is to build a small, working functional programming language in Malayalam using Racket and Shplait. I want to understand the different stages of language implementation rather than simply build a language from scratch without understanding how it works.

Once the initial implementation is complete, I would like to explore the following:

- [ANTLR](https://www.antlr.org/) for lexer and parser generation.
- [MLIR](https://mlir.llvm.org/) for intermediate representation and compiler transformations.
- [LLVM](https://llvm.org/) for optimization and native code generation.
- Compiler optimization techniques such as constant folding and partial evaluation.
- Tree-sitter and Language Server Protocol (LSP) for editor support.
- [Lean](https://leanprover.github.io/) for exploring the formal verification of language semantics and compiler transformations.

These are long-term goals and are not part of the initial implementation. My priority is to complete a working version of the language before extending it with modern compiler infrastructure.

This project is primarily a learning experience for me, and I expect its implementation to evolve as I gain a better understanding of programming languages, type systems, and compilers.


## Language Specification — v0.1

The initial syntax, grammar and lexical specification are frozen for v0.1. The focus from this point onward is on implementing and validating the language rather than introducing new language features. Any changes to the grammar during v0.1 will be limited to correcting demonstrated inconsistencies or implementation defects. New syntax, language features and compiler infrastructure will be considered in future versions.

***
#### **This is a work in progress.**