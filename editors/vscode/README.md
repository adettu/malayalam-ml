# Malayalam-ML for VS Code

This experimental extension adds syntax highlighting, keyword suggestions, snippets, and a graphical output panel to the existing Malayalam-ML v0.1 compiler. It does not replace the compiler or add any source syntax.

## Try locally

Install Racket 9.3 and Malayalam-ML first. From the repository root:

```sh
raco mlml --show-values examples/syntax/03-functions.mlml
code --extensionDevelopmentPath="$(pwd -P)/editors/vscode" "$(pwd -P)"
```

If the `code` command is not available on macOS, open VS Code, run **Shell Command: Install 'code' command in PATH** from the Command Palette, and retry. Alternatively, open `editors/vscode` as a folder and press F5 to start an Extension Development Host, then open the repository in that host.

Open `examples/syntax/03-functions.mlml` in the development host. Click the play icon at the top right or choose **Malayalam-ML: Run Current File** from the Command Palette. The output panel should display 25. The runner saves the file before invoking the installed `raco mlml --show-values` command.

If the runner cannot find `raco`, set **Malayalam-ML: Raco Path** in Settings, for example:

```json
{
  "mlml.racoPath": "/Applications/Racket v9.3/bin/raco"
}
```

## Typing assistance

| Type | Suggested Malayalam keyword |
| --- | --- |
| def | നിർവചനം |
| fun | ഫലനം |
| if | എങ്കിൽ |
| else | അല്ലെങ്കിൽ |
| true | ശരി |
| false | തെറ്റ് |
| int | പൂർണ്ണസംഖ്യ |
| bool | ബൂലിയൻ |
| string | വാക്യം |

Accept suggestions with Enter or Tab, or trigger the suggestion list with Control+Space. English aliases are editor completions, not valid Malayalam-ML keywords in saved source code. The editor also provides the snippets `defn`, `fun1`, and `ifblock`.

The output panel uses browser text shaping and a Malayalam font fallback stack. Installing Noto Sans Malayalam locally may improve rendering. The extension does not alter VS Code's source-editor or terminal renderer, and it does not transliterate arbitrary words. Completion is keyword-based, not type-aware. Diagnostics appear in the output panel, not as editor squiggles.

## Tests

From `editors/vscode`:

```sh
npm test
```

No npm dependencies or build step are required. Testing in the Extension Development Host is still required.
