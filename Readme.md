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

The project is still in its early stages. So far, I have worked on the following:

-  ~~Defined the initial syntax of the language.~~
-  ~~Defined the formal grammar using EBNF.~~
-  ~~Defined the lexical specification.~~
-  ~~Created example programs in Malayalam.~~
-  ~~Set up the initial project structure.~~
-  ~~Defined the token representation and source location structures.~~
- ~~Complete the lexer using Racket's parser-tools.~~
- ~~Implement the parser and abstract syntax tree (AST).~~
- Integrate the language with Shplait.
- Support Malayalam error messages and diagnostics.
- Complete testing and documentation.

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