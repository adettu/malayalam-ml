#lang racket
(require racket/match "../ast/ast.rkt" "diagnostics.rkt")
(provide validate-program)
(define (validate-program ast)
  (define env (make-hasheq))
  (define (resolve name span scope)
    (unless (hash-has-key? scope name)
      (fail-mlml span "നിർവചിക്കാത്ത പേര്: ~a" name))
    (hash-ref scope name))
  (define (walk expr scope)
    (match expr
      [(identifier-expr name span) (resolve name span scope) (void)]
      [(call-expr name args span)
       (define arity (resolve name span scope))
       (when (and (exact-integer? arity) (not (= arity (length args))))
         (fail-mlml span "~a: പ്രതീക്ഷിക്കുന്ന ആർഗ്യുമെന്റുകളുടെ എണ്ണം ~a; ലഭിച്ചത് ~a" name arity (length args)))
       (for-each (lambda (arg) (walk arg scope)) args)]
      [(binary-expr _ l r _) (walk l scope) (walk r scope)]
      [(unary-expr _ operand _) (walk operand scope)]
      [(conditional-expr c t f _) (walk c scope) (walk t scope) (walk f scope)]
      [(or (integer-expr _ _) (boolean-expr _ _) (string-expr _ _)) (void)]))
  (define (fresh name span)
    (when (hash-has-key? env name)
      (fail-mlml span "പേര് വീണ്ടും നിർവചിച്ചിരിക്കുന്നു: ~a" name)))
  (let loop ([defs (program-definitions ast)] [pending #f])
    (match defs
      ['() (when pending (fail-mlml (type-declaration-span pending) "തരപ്രഖ്യാപനത്തിന് നിർവചനം ഇല്ല: ~a" (type-declaration-name pending)))]
      [(cons d rest)
       (define name (match d [(type-declaration n _ _) n] [(value-definition n _ _) n] [(function-definition n _ _ _) n]))
       (when (and pending (or (type-declaration? d) (not (eq? name (type-declaration-name pending)))))
         (fail-mlml (type-declaration-span pending) "തരപ്രഖ്യാപനത്തിന് തൊട്ടുപിന്നാലെ അതിന്റെ നിർവചനം വേണം: ~a" (type-declaration-name pending)))
       (match d
         [(type-declaration _ _ span) (fresh name span) (loop rest d)]
         [(value-definition _ expr span)
          (fresh name span) (walk expr env) (hash-set! env name #f) (loop rest #f)]
         [(function-definition _ params body span)
          (fresh name span)
          (when (check-duplicates params) (fail-mlml span "ആവർത്തിച്ച പരാമീറ്റർ: ~a" name))
          (when pending
            (define type (type-declaration-type pending))
            (unless (and (function-type? type) (= (length params) (length (function-type-parameter-types type))))
              (fail-mlml (type-declaration-span pending) "ഫലനത്തിന്റെ തരപ്രഖ്യാപനം പൊരുത്തപ്പെടുന്നില്ല: ~a" name)))
          (define scope (hash-copy env))
          (for ([p params]) (hash-set! scope p #f))
          (walk body scope)
          (hash-set! env name (length params))
          (loop rest #f)])]))
  ast)
