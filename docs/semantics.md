# Malayalam-ML — Semantics and Shplait Elaboration

Version 0.1 | Specification draft

## 1. Abstract syntax

The AST can use English implementation names while the concrete syntax remains Malayalam. Each node retains its source span.

```text
Program  = sequence of declarations
Decl     = Value(name, expr)
         | Function(name, parameters, expr)
         | Annotation(name, type)
Expr     = Int(value) | Bool(value) | Str(value) | Var(name)
         | Unary(op, expr) | Binary(op, left, right)
         | Call(name, arguments)
         | If(condition, then_expr, else_expr)
Type     = Int | Bool | String | FunctionType(parameter_types, result_type)
```

The parser discards grouping parentheses and normalizes single-expression layout blocks to their enclosed expression, retaining the relevant spans. Its conditional-suffix production yields If. A primary identifier followed by the argument parentheses yields Call. Arithmetic sequences are folded left; unary minus binds more tightly than multiplication or division.

Before elaboration, pair annotations with their matching immediate next declaration. The resulting typed declaration has an optional explicit type.

## 2. Names and scope

The source environment begins empty. Process declarations in source order, including name resolution and type acceptance before a declaration becomes visible to later ones. Resolve the body of a value definition against the previous environment. Resolve a function body against the previous environment extended with its distinct formal parameters; its new function name is not in scope inside its body. A parameter may shadow an earlier top-level binding. All names use NFC identifier equality.

Reject duplicate top-level names, duplicate parameters, undefined names and invalid annotation placement. A function may return a previously defined function value or receive a function through a parameter. Calls require an identifier as callee, exact arity and correctly typed arguments. Forward references and recursion are not allowed, even when Shplait could handle them.

For hygienic elaboration, assign each resolved binder a fresh backend name, such as mlv_0, mlv_1, and use that same name at every resolved occurrence. Maintain a reverse map to original Malayalam or English spellings and spans. Never pass arbitrary user identifiers through as backend keywords. The readable names in examples below are illustrative only.

## 3. Dynamic semantics

The value domain consists of arbitrary-precision integers, booleans, strings and closures. The evaluation environment maps resolved identifiers to values. In the mathematical description, rho denotes an environment.

| Expression | Evaluation |
|---|---|
| Integer, boolean, string | The corresponding value |
| Identifier x | Look up x in rho |
| Unary minus | Evaluate operand and negate the integer |
| Binary arithmetic | Evaluate left operand, then right operand, and apply the integer operation |
| Ordered comparison | Evaluate both integer operands left to right, return Boolean |
| Equality / inequality | Compare two values of the same primitive type, using exact integer/Boolean equality or decoded Unicode string equality |
| Call f(e1, ..., en) | Look up closure f; evaluate arguments left to right; run its body under the captured lexical environment extended with the parameter-to-argument bindings |
| If(c, a, b) | Evaluate c; evaluate a only if true, otherwise b |
| Block | Evaluate its single expression |

Integer division truncates toward zero, including negative operands; division by zero fails at runtime. Strings compare by their decoded contents without normalization. There are no implicit type conversions.

A value definition evaluates its right-hand side in the current environment and extends it with the resulting value. A function definition extends the environment with a closure capturing its lexical environment; the body is not evaluated until application. An annotation has no runtime effect. A file evaluates definitions sequentially; an error stops execution. There is no automatic print or source-level output operation. The test harness can inspect selected final bindings.

## 4. Elaboration into Shplait

Use Shplait as the type-checking and execution backend, in its normal typed, eager mode. Generate a module headed by #lang shplait. An initial prototype can generate source text; a later macro/reader implementation may elaborate directly into syntax objects. Use an AST-driven emitter, not global textual replacement.

### 4.1 Direct mappings

| Malayalam-ML | Shplait target |
|---|---|
| നിർവചനം x = e | def x = E |
| ഫലനം f(x, y) = e | fun f(x, y): E |
| ശരി / തെറ്റ് | #true / #false |
| പൂർണ്ണസംഖ്യ | Int |
| ബൂലിയൻ | Boolean |
| വാക്യം | String |
| + - * / | Corresponding integer operators |
| == != < > <= >= | Corresponding comparison operators |
| f(a, b) | f(A, B) |
| c എങ്കിൽ: a അല്ലെങ്കിൽ: b | if C, followed by the two bar-separated branches |

E, A, B and C denote recursively elaborated expressions, not literal output. Parenthesize ordinary unary and binary expressions explicitly to preserve the source AST. This is important because Shplait restricts certain unparenthesized combinations of multiplication and division. Use a proper backend string-literal escaping routine rather than inserting raw string content.

### 4.2 Values and function definitions

Source:

```text
നിർവചനം സംഖ്യ = 10
ഫലനം വർഗം(x) = x * x
നിർവചനം ഫലം = വർഗം(സംഖ്യ)
```

Illustrative target:

```racket
#lang shplait
def num = 10
fun square(x):
  (x * x)
def result = square(num)
```

For a multiline expression, emit a Shplait colon body (for def or fun) and a properly indented expression. Source and target indentation need not be identical.

### 4.3 Conditional expression

Source:

```text
ഫലനം കേവലമൂല്യം(x) =
    x >= 0 എങ്കിൽ:
        x
    അല്ലെങ്കിൽ:
        -x
```

Illustrative target:

```racket
#lang shplait
fun absolute(x):
  if (x >= 0)
  | x
  | (-x)
```

Emit nested conditional alternatives using Shplait's block syntax and appropriate indentation; test the nested case specifically. Parenthesization and layout are tasks of the backend emitter.

### 4.4 Explicit type declarations

Source:

```text
സംഖ്യ : പൂർണ്ണസംഖ്യ
നിർവചനം സംഖ്യ = 10

സങ്കലനം : (പൂർണ്ണസംഖ്യ, പൂർണ്ണസംഖ്യ) -> പൂർണ്ണസംഖ്യ
ഫലനം സങ്കലനം(x, y) = x + y
```

Illustrative target:

```racket
#lang shplait
def num :: Int = 10
fun add(x :: Int, y :: Int) :: Int:
  (x + y)
```

A value annotation attaches to the emitted def name. A function annotation is split by its outermost arrow into parameter types and result type. Reject a nonfunction annotation on a function definition or a signature with mismatched arity. Preserve nested function type grouping. An unannotated, inferable definition uses the concrete type accepted through the backend interface.

## 5. Backend acceptance boundary

Shplait is more expressive than this core. Successful Shplait expansion alone does not prove that a Malayalam-ML program conforms to the specification.

The frontend must enforce:
- Surface syntax and sequential nonrecursive scope.
- Concrete (monomorphic) binding types determined independently of downstream uses.
- Primitive-only equality for == and !=.
- Type signature pairing and arity.

Use Shplait as the final type-checking and execution backend. The frontend performs a restricted-core monomorphic constraint pass over the AST to reject unresolved binding types and nonprimitive equality operands without relying on Shplait's private inference interfaces. It uses concrete source annotations to resolve otherwise underconstrained types and freezes each accepted binding before processing later definitions. Ordinary inconsistent type constraints remain delegated to Shplait so that backend diagnostics retain their original source mapping. Source emission alone is not a complete type check; normal execution performs the backend type check before evaluating the generated module. Do not claim restricted-core conformance until these checks are demonstrably enforced.

The generated target must use no source-exposed Shplait primitives outside the core.

## 6. Diagnostics

Errors belong to one of these phases:

| Phase | Example |
|---|---|
| Lexical | Invalid character, malformed string, invalid dedent |
| Syntax | Missing comma, missing else branch, invalid keyword placement |
| Static scope | Undefined name or duplicate definition |
| Static annotation/type | Wrong argument count, incompatible types, unconstrained type |
| Runtime | Division by zero |
| Implementation/backend | Unsupported lowering or unexpected Shplait exception |

A diagnostic record contains a stable error code, source span, Malayalam message and optional details (expected and actual types, original identifier, related spans). Keep the raw backend details available in debug mode, not as the normal learner-facing message. A fallback must show the original source position where available rather than inventing a location. Generation, expansion/type checking and execution must each be covered by exception handling.

Illustrative Malayalam messages :

| Code | Message |
|---|---|
| E_LEX_CHAR | അസാധുവായ ചിഹ്നം. |
| E_SYN_ELSE | അല്ലെങ്കിൽ എന്ന ഭാഗം ആവശ്യമാണ്. |
| E_SCOPE_UNBOUND | ഈ പേര് നിർവചിച്ചിട്ടില്ല. |
| E_TYPE_MISMATCH | പ്രതീക്ഷിച്ച തരവും ലഭിച്ച തരവും വ്യത്യസ്തമാണ്. |
| E_TYPE_UNRESOLVED | തരം വ്യക്തമാക്കുക. |
| E_RUNTIME_DIV_ZERO | പൂജ്യം കൊണ്ട് ഹരിക്കാൻ കഴിയില്ല. |

## 7. Backend conformance checks

~~Verify positive and negative integer division, mixed arithmetic precedence, unary minus, Unicode strings and escapes, both conditional branches, nested conditionals, function-valued parameters and results, same-primitive equality, rejection of function equality, explicit and inferred types, rejection of polymorphic/underconstrained bindings, and all source-localized errors.~~

The official [Shplait definitions](https://docs.racket-lang.org/shplait/sec_defn.html), [conditionals](https://docs.racket-lang.org/shplait/sec_cond.html), [types](https://docs.racket-lang.org/shplait/sec_type.html) and [built-in operations](https://docs.racket-lang.org/shplait/sec_builtin.html) documentation. The documented behavior supports the basic mappings, including integer division and Boolean syntax. Execute the emitted modules in the installed backend before treating these examples as verified.

NB: This dcoument has been genetated by ChatGPT and may contain errors.
