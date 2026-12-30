# Malayalam-ML v0.1.0 release checklist

Run from the repository root on the development machine.

## Package and CLI

- [ ] Install with `raco pkg install --auto --link --name malayalam-ml "$(pwd -P)"`.
- [ ] Run `raco mlml --help`.
- [ ] Run `raco mlml --show-values examples/syntax/03-functions.mlml`; expect 25.
- [ ] Run all five example files without `--show-values`; expect successful, silent execution.
- [ ] Verify a source file with a type error returns a nonzero exit status and includes an original source location.
- [ ] Verify `--emit` generates a runnable Shplait module.

## Regression suite

```sh
raco test tests/lexer/lexer-test.rkt tests/parser/parser-test.rkt
raco test -x mlml/
raco test -s restricted-core mlml/tests/end-to-end-tests.rkt
```

Expected counts: 103, 84 and 3 respectively (190 total). Do not include the separately run individual subsets again in this total.

- [ ] All suites pass on the development machine.
- [ ] GitHub Actions passes on the Linux runner.
- [ ] Confirm the documented Unicode limitations, including scalar-column locations and editor font requirements.

## Release review

- [ ] Decide on a license before distributing the source as an open-source project.
- [ ] Confirm attribution and project description.
- [ ] Review the diff and ensure all source files and tests are tracked.
- [ ] Record the installed Racket and Shplait versions/checksums used for the release.
- [ ] Ensure `info.rkt` reports version 0.1.0.
- [ ] Confirm no unexpected generated or private files are staged.

After the checklist passes and the release commit is accepted:

```sh
git tag -a v0.1.0 -m "Malayalam-ML v0.1.0"
git push origin v0.1.0
```

Create the GitHub release for that tag. State the restricted v0.1 language scope and the Racket/Shplait prerequisites. Package-catalog publication and editor tooling are separate follow-up tasks.
