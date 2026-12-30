# Malayalam-ML Type System
## 1. Scope and conventions

Version 0.1 specifies a monomorphic, sequential, nonrecursive core. Shplait is the intended inference and execution backend. These declarative rules are not an inference algorithm or a complete model of Shplait. To enforce this restricted core, the frontend must reject unsupported constructs and require a concrete monotype for each binding (using annotations when inference leaves unresolved type variables). Alternatively, a future revision may explicitly admit Shplait polymorphism.

Environments are finite maps; parameter bindings shadow outer bindings. All function arities are positive. Source annotations are paired with the immediately following matching definition before typing. Unpaired, duplicate or late annotations are rejected. The initial environment is empty.

## 2.1 Type syntax
The formal type language is:

```math
\tau ::= \mathrm{Int}
\mid \mathrm{Bool}
\mid \mathrm{String}
\mid (\tau_1,\ldots,\tau_n)\to\tau
```

Where $n\geq 1$.

| Formal notation | Meaning |
|---|---|
| $\mathrm{Int}$ | പൂർണ്ണസംഖ്യ |
| $\mathrm{Bool}$ | ബൂലിയൻ |
| $\mathrm{String}$ | വാക്യം |
| $\tau_1\to\tau_2$ | ഫലന തരം |
| $\Gamma$ | Typing environment |
| $e$ | വ്യഞ്ജകം |
| $x$ | തിരിച്ചറിയൽനാമം |
The type system uses the standard typing judgment:

```math
\Gamma\vdash e:\tau
```

This means that expression $e$ has type $\tau$ under typing environment $\Gamma$.
## 2.2 Literal typing rules
### T-Int — Integer

```math
\frac{n\in\mathbb Z}
{\Gamma\vdash n:\mathrm{Int}}
```

### T-Bool — Boolean

```math
\frac{b\in\{\mathrm{true},\mathrm{false}\}}
{\Gamma\vdash b:\mathrm{Bool}}
```

### T-String — String

```math
\frac{s\text{ is a string literal}}
{\Gamma\vdash s:\mathrm{String}}
```

These rules establish the types of literal expressions without requiring any identifier lookup.
## 2.3 Identifier rule
### T-Var

```math
\frac{x:\tau\in\Gamma}
{\Gamma\vdash x:\tau}
```

An identifier is well-typed if its type exists in the typing environment.

For example, given:
```text
നിർവചനം സംഖ്യ = 10
```


The environment becomes (using num as the mathematical name for സംഖ്യ):

```math
\Gamma=\{\mathrm{num}:\mathrm{Int}\}
```

Subsequent references to സംഖ്യ have type Int.
## 2.4 Arithmetic rules
### T-Arithmetic

```math
\frac{
\Gamma\vdash e_1:\mathrm{Int}
\qquad
\Gamma\vdash e_2:\mathrm{Int}
}{
\Gamma\vdash e_1\mathbin{\odot}e_2:\mathrm{Int}
}
```

Where:

```math
\odot\in\{+,-,*,/\}
```

### T-Negation

```math
\frac{\Gamma\vdash e:\mathrm{Int}}
{\Gamma\vdash -e:\mathrm{Int}}
```

Examples:

| Expression | Type |
|---|---|
| 10 + 20 | Int |
| 10 * 20 | Int |
| -10 | Int |
| 10 + ശരി | Type error |
| `10 * "മലയാളം"` | Type error |
Division by zero is a runtime error rather than a type error. Integer division is provisionally specified as truncation toward zero; the backend mapping must be tested. Equality restrictions must also be enforced if Shplait accepts a broader set of operands.
## 2.5 Comparison rules
### T-Comparison

```math
\frac{
\Gamma\vdash e_1:\mathrm{Int}
\qquad
\Gamma\vdash e_2:\mathrm{Int}
}{
\Gamma\vdash e_1\mathbin{\odot}e_2:\mathrm{Bool}
}
```

Where:

```math
\odot\in\{<,>,\leq,\geq\}
```

### T-Equality

```math
\frac{
\Gamma\vdash e_1:\tau
\qquad
\Gamma\vdash e_2:\tau
\qquad
\tau\in\{\mathrm{Int},\mathrm{Bool},\mathrm{String}\}
}{
\Gamma\vdash e_1\mathbin{\odot}e_2:\mathrm{Bool}
}
```

Where:

```math
\odot\in\{==,\neq\}
```

Equality is restricted to operands of the same primitive type in v0.1.
## 2.6 Conditional rule
### T-If

```math
\frac{
\Gamma\vdash e_c:\mathrm{Bool}
\qquad
\Gamma\vdash e_1:\tau
\qquad
\Gamma\vdash e_2:\tau
}{
\Gamma\vdash
\mathrm{if}\ e_c\ \mathrm{then}\ e_1\
\mathrm{else}\ e_2:\tau
}
```

This rule establishes three requirements:
- The condition must be Boolean.
- Both branches must have the same type.
- The entire conditional expression has the type of its branches.
Valid example:
```text
ഫലനം കേവലമൂല്യം(x) =
    x >= 0 എങ്കിൽ:
        x
    അല്ലെങ്കിൽ:
        -x
```


Invalid example:
```text
ഫലനം പരിശോധന(x) =
    x >= 0 എങ്കിൽ:
        10
    അല്ലെങ്കിൽ:
        തെറ്റ്
```


The first branch has type Int, whereas the second branch has type Bool.
## 2.7 Value definition rule
Definitions extend the typing environment. Introduce a separate judgment for declarations:

```math
\Gamma\vdash d\Rightarrow\Gamma'
```

This means that checking definition $d$ transforms environment $\Gamma$ into environment $\Gamma'$.

### T-Def

```math
\frac{
\Gamma\vdash e:\tau
\qquad
x\notin\operatorname{dom}(\Gamma)
}{
\Gamma\vdash
\mathrm{def}\ x=e
\Rightarrow\Gamma[x\mapsto\tau]
}
```

This rule extends the environment and rejects duplicate top-level names. Immutability is additionally enforced by the absence of assignment syntax.
## 2.8 Function definition rule
### T-Fun

```math
\frac{
\begin{gathered}
\Gamma[x_1:\tau_1,\ldots,x_n:\tau_n]\vdash e:\tau_r\\
f\notin\operatorname{dom}(\Gamma)\qquad
\forall i\ne j,\ x_i\ne x_j
\end{gathered}
}{
\Gamma\vdash
\mathrm{fun}\ f(x_1,\ldots,x_n)=e
\Rightarrow
\Gamma[f\mapsto(\tau_1,\ldots,\tau_n)\to\tau_r]
}
```

This is the basic nonrecursive function rule, assuming fresh function names and distinct parameter names.

For example:
```text
ഫലനം സങ്കലനം(x, y) = x + y
```


The unique concrete function type satisfying these constraints is (add denotes സങ്കലനം):

```math
\mathrm{add}:
(\mathrm{Int},\mathrm{Int})\to\mathrm{Int}
```

## 2.9 Function application rule
### T-App

```math
\frac{
\Gamma\vdash f:(\tau_1,\ldots,\tau_n)\to\tau_r
\qquad
\Gamma\vdash e_i:\tau_i\quad(1\leq i\leq n)
}{
\Gamma\vdash f(e_1,\ldots,e_n):\tau_r
}
```

The number of arguments must equal the number of parameters, and each argument must have its corresponding parameter type.

| Application | Result |
|---|---|
| സങ്കലനം(10, 20) | Int |
| സങ്കലനം(10, ശരി) | Type error |
| സങ്കലനം(10) | Arity error |
| സങ്കലനം(10, 20, 30) | Arity error |
## 2.10 Explicit type annotation rule
### T-Annotation

```math
\frac{
\Gamma\vdash e:\tau
\qquad
x\notin\operatorname{dom}(\Gamma)
}{
\Gamma\vdash
(x:\tau;\ \mathrm{def}\ x=e)
\Rightarrow\Gamma[x\mapsto\tau]
}
```

The annotation and its associated definition must agree.

Valid:
```text
സംഖ്യ : പൂർണ്ണസംഖ്യ
നിർവചനം സംഖ്യ = 10
```


Invalid:
```text
സംഖ്യ : പൂർണ്ണസംഖ്യ
നിർവചനം സംഖ്യ = ശരി
```


The frontend must associate separate type declarations with their corresponding definitions before elaborating them into Shplait.
## 2.11 Block rule
### T-Block

```math
\frac{\Gamma\vdash e:\tau}
{\Gamma\vdash\operatorname{block}(e):\tau}
```

Since v0.1 blocks contain exactly one expression, the type of a block is simply the type of its expression.
## 3. Example of a complete typing derivation
Consider:
```text
ഫലനം വർഗം(x) = x * x
നിർവചനം ഫലം = വർഗം(5)
```


Assume:

```math
\Gamma_1=\{x:\mathrm{Int}\}
```

The function body's typing derivation is:

```math
\frac{
\displaystyle\frac{x:\mathrm{Int}\in\Gamma_1}
{\Gamma_1\vdash x:\mathrm{Int}}
\qquad
\displaystyle\frac{x:\mathrm{Int}\in\Gamma_1}
{\Gamma_1\vdash x:\mathrm{Int}}
}{
\Gamma_1\vdash x*x:\mathrm{Int}
}
```

Therefore, the function has type:

```math
\mathrm{square}:\mathrm{Int}\to\mathrm{Int}
```

Let $\Gamma_2=\{\mathrm{square}:\mathrm{Int}\to\mathrm{Int}\}$, where square denotes വർഗം. The function application is then checked:

```math
\frac{
\Gamma_2\vdash\mathrm{square}:
\mathrm{Int}\to\mathrm{Int}
\qquad
\Gamma_2\vdash5:\mathrm{Int}
}{
\Gamma_2\vdash\mathrm{square}(5):\mathrm{Int}
}
```

The final environment is (result denotes ഫലം):

```math
\Gamma_3=
\begin{cases}
\mathrm{square}:\mathrm{Int}\to\mathrm{Int}\\
\mathrm{result}:\mathrm{Int}
\end{cases}
```

This is the formal justification for why the program is well-typed.

## 4. Annotated functions

### T-Fun-Annotation

Let $\tau_f=(\tau_1,\ldots,\tau_n)\to\tau_r$ and let the annotation and definition have the same name and arity.

```math
\frac{\begin{gathered}
\Gamma[x_1:\tau_1,\ldots,x_n:\tau_n]\vdash e:\tau_r\\
f\notin\operatorname{dom}(\Gamma)\qquad \forall i\ne j,\ x_i\ne x_j
\end{gathered}}{\Gamma\vdash(f:\tau_f;\ \mathrm{fun}\ f(\overline{x})=e)\Rightarrow\Gamma[f\mapsto\tau_f]}
```

```text
വർഗം : പൂർണ്ണസംഖ്യ -> പൂർണ്ണസംഖ്യ
ഫലനം വർഗം(x) = x * x
```

## 5. Whole-program typing

After annotation pairing, a program is a sequence of definitions (including annotated definitions). The following rules reuse the declaration judgment for sequences.

### T-Program-Empty

```math
\frac{}{\Gamma\vdash\epsilon\Rightarrow\Gamma}
```

### T-Program-Sequence

```math
\frac{\Gamma\vdash d\Rightarrow\Gamma'\qquad\Gamma'\vdash P\Rightarrow\Gamma''}{\Gamma\vdash d;P\Rightarrow\Gamma''}
```

A program is well-typed if there exists a final environment $\Gamma_f$ such that $\varnothing\vdash P\Rightarrow\Gamma_f$. Forward references and recursive definitions are excluded from this core. Parentheses preserve expression type.

## 6. Inference and backend obligations

The declarative rules describe valid typings, not how to find them. For example, an unannotated identity function has many possible monomorphic typings; it does not have a unique concrete inferred type. Under the proposed restricted-core policy, require an annotation when no concrete type is determined. Shplait may infer a polymorphic type instead. The frontend must enforce the chosen policy or revise this specification to admit polymorphism.

Type annotations are erased after checking or translated into equivalent Shplait annotations. A function annotation must match its parameter count and result type. Arity mismatches and undefined identifiers are static errors. The frontend must preserve the sequential visibility policy even if the backend allows forward references.

## 7. Validation cases

| Source expression or condition | Expected result |
|---|---|
| `10 + 20 * 30` | Int |
| `ശരി == തെറ്റ്` | Bool |
| `10 == ശരി` | Type error |
| `-ശരി` | Type error |
| Undefined identifier | Static error |
| Duplicate parameter | Static error |
| Wrong argument count | Static error |
| Unpaired type annotation | Static error |
| Mismatched conditional branches | Type error |
| `10 / 0` | Well-typed; runtime error |

## 8. Specification status

This is a completed draft of the restricted core, not a mechanically verified type system. The monomorphic inference policy, annotation pairing, integer division, equality restrictions and backend mappings require implementation tests. The frontend checks restricted-core monomorphism and primitive-only equality; Shplait remains the final type-checking and execution backend.

