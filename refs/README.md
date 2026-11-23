# TaML — a Tamil-keyword skin over Shplait

`#lang taml` is a *very thin* shim over [Shplait](https://docs.racket-lang.org/shplait/).
A `.rhm` file that begins with `#lang taml` is transliterated to ordinary Shplait
source and then handed to Shplait's own reader — so it **is** a Shplait program,
same types, same semantics, just Tamil keywords.

## Why a transliterating reader (and not just renamed bindings)

Shplait uses the Shrubbery reader, whose lexer only allows Unicode *alphabetic*
characters in identifiers. Tamil combining marks — above all the pulli/virama
`்` (U+0BCD, category Mn) — are not alphabetic, so shrubbery rejects most Tamil
words (`முக்கியம்`, `கூட்டுத்தொகை`, …) before any binding is even resolved.

So the shim works at the reader level (`taml/translit.rkt`):

- recognised **keyword words** → their Shplait keyword (`ஆனால்` → `if`, …);
- any other **Tamil-bearing word** → a deterministic ASCII romanisation
  (`முக்கியம்` → `mukkiyam`, so it's a legal shrubbery identifier);
- **string literals and comments** are copied through verbatim (Tamil kept);
- whitespace/layout is untouched, so indentation is preserved.

## Keyword map

| Tamil | Shplait | | Tamil | Shplait |
|-------|---------|-|-------|---------|
| `வரையறை` | `def` | | `வகை` | `type` |
| `செயல்` | `fun` | | `பொருத்து` | `match` |
| `விடு` | `let` | | `சரிபார்` | `check` |
| `தொகுதி` | `block` | | `சமம்` | `~is` |
| `ஆனால்` | `if` | | `முழு_எண்` | `Int` |
| `இல்லையெனில்` | `~else` | | `சரம்` | `String` |
| `நிபந்தனை` | `cond` | | `உண்மை` / `பொய்` | `#true` / `#false` |

Plus a few builtins so demos read fully in Tamil: `எழுது` → `println`,
`சரமாக்கு` → `to_string`, `இணை` → `string_append`.

## Demos

- [`முக்கியம்.rhm`](முக்கியம்.rhm) — the program from the posted image
  (a C `main`), rewritten in Shplait style: no mutation, and the `while` loop
  becomes recursion. `முக்கியம்()` returns `100` and prints `கூட்டுத்தொகை: 100`.
- [`மரம்.rhm`](மரம்.rhm) — an integer tree, showing `வகை` (type) and
  `பொருத்து` (match).

Run:

```bash
racket முக்கியம்.rhm
racket மரம்.rhm
```

## One caveat

Because the reader keeps whitespace but changes token widths, **hand-aligned
multi-line continuations inside `(...)`/`[...]` break** (Shrubbery requires
continuation lines to align at the first element's column). Keep such calls on
one line, or split them with intermediate `வரையறை` bindings in a `தொகுதி:`
block, as `மரம்.rhm` does. Line-start `|` alignment (for `ஆனால்`/`பொருத்து`)
is unaffected.

## Install

The `taml` collection is linked as a package:

```bash
raco pkg install --link --scope user taml
```
