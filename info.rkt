#lang info

(define collection "malayalam-ml")
(define version "0.1.0")
(define pkg-desc "A Malayalam-first statically typed functional language")
(define deps '("base" "parser-tools-lib" "brag-lib" "shplait"))
(define build-deps '("rackunit-lib"))
(define compile-omit-paths '("experiments" "tests" "refs" "extras"))
(define raco-commands
  '(("mlml" (submod malayalam-ml/mlml/main main)
     "run or emit Malayalam-ML source" #f)))
