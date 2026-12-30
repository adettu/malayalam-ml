const vscode = require("vscode");
const { spawn } = require("node:child_process");
const path = require("node:path");
const { completionContext, matchingKeywords, escapeHtml } = require("./helpers");

let running;
let panel;

function render(status, stdout = "", stderr = "") {
  if (!panel) return;
  panel.webview.html = `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline';">
<style>
body { padding: 20px; color: var(--vscode-editor-foreground); background: var(--vscode-editor-background); font-family: var(--vscode-font-family), sans-serif; }
h1 { font-size: 1.4rem; margin: 0 0 12px; }
h2 { font-size: 1rem; font-weight: 600; margin-top: 20px; }
.status { color: var(--vscode-descriptionForeground); }
pre { white-space: pre-wrap; overflow-wrap: anywhere; font-family: "Noto Sans Malayalam", "Malayalam Sangam MN", Manjari, Rachana, system-ui, sans-serif; font-size: 17px; line-height: 1.9; border: 1px solid var(--vscode-panel-border, #777); border-radius: 6px; padding: 14px; user-select: text; }
.error { color: var(--vscode-errorForeground, #db6060); }
</style>
</head>
<body>
<h1>Malayalam-ML</h1>
<p class="status">${escapeHtml(status)}</p>
<h2>Output</h2>
<pre lang="ml">${escapeHtml(stdout || "(no output)")}</pre>
${stderr ? `<h2>Diagnostics</h2><pre class="error" lang="ml">${escapeHtml(stderr)}</pre>` : ""}
</body>
</html>`;
}

function openOutput() {
  if (panel) {
    panel.reveal(vscode.ViewColumn.Beside, true);
    return;
  }
  panel = vscode.window.createWebviewPanel(
    "mlml.output", "Malayalam-ML Output",
    { viewColumn: vscode.ViewColumn.Beside, preserveFocus: true },
    { enableScripts: false, localResourceRoots: [] }
  );
  panel.onDidDispose(() => {
    panel = undefined;
    if (running) running.kill();
  });
}

async function runCurrentFile() {
  const editor = vscode.window.activeTextEditor;
  if (!editor || editor.document.languageId !== "mlml" || editor.document.uri.scheme !== "file") {
    vscode.window.showWarningMessage("Open and save a .mlml file first.");
    return;
  }
  if (!vscode.workspace.isTrusted) {
    vscode.window.showWarningMessage("Running Malayalam-ML requires a trusted workspace.");
    return;
  }
  if (running) {
    vscode.window.showInformationMessage("A Malayalam-ML program is already running.");
    return;
  }
  const document = editor.document;
  if (document.isDirty && !(await document.save())) return;
  if (running) return;

  const file = document.uri.fsPath;
  const raco = vscode.workspace.getConfiguration("mlml").get("racoPath") || "raco";
  openOutput();
  render("Running " + path.basename(file) + "…");
  let child;
  try {
    child = spawn(raco, ["mlml", "--show-values", "--", file], {
      cwd: path.dirname(file),
      shell: false,
      windowsHide: true,
      stdio: ["ignore", "pipe", "pipe"]
    });
  } catch (error) {
    render("Could not start Racket", "", error.message);
    return;
  }

  running = child;
  let stdout = "";
  let stderr = "";
  const limit = 1024 * 1024;
  let truncated = false;
  function collect(previous, chunk) {
    if (previous.length + chunk.length > limit) truncated = true;
    return (previous + chunk).slice(0, limit);
  }
  child.stdout.setEncoding("utf8");
  child.stderr.setEncoding("utf8");
  child.stdout.on("data", chunk => { stdout = collect(stdout, chunk); });
  child.stderr.on("data", chunk => { stderr = collect(stderr, chunk); });
  let finished = false;
  function finish(status) {
    if (finished) return;
    finished = true;
    if (running === child) running = undefined;
    if (truncated) stderr += "\nOutput truncated by the editor.\n";
    render(status, stdout, stderr);
  }
  child.once("error", error => {
    stderr += error.message + "\nCheck the Malayalam-ML: Raco Path setting and confirm raco mlml works.";
    finish("Could not start Racket");
  });
  child.once("close", (code, signal) =>
    finish(signal ? "Stopped (" + signal + ")" :
      code === 0 ? "Execution completed" : "Execution failed (exit " + code + ")")
  );
}

function activate(context) {
  context.subscriptions.push(
    vscode.commands.registerCommand("mlml.run", runCurrentFile),
    vscode.commands.registerCommand("mlml.stop", () => {
      if (running) running.kill();
    }),
    vscode.languages.registerCompletionItemProvider({ language: "mlml", scheme: "file" }, {
      provideCompletionItems(document, position) {
        const before = document.lineAt(position.line).text.slice(0, position.character);
        const prefix = completionContext(before);
        if (prefix === null) return [];
        const start = position.translate(0, -prefix.length);
        return matchingKeywords(prefix).map(([alias, word, detail]) => {
          const item = new vscode.CompletionItem(word, vscode.CompletionItemKind.Keyword);
          item.detail = detail + " (" + alias + ")";
          item.filterText = /^[A-Za-z]/.test(prefix) ? alias : word;
          item.insertText = word;
          item.range = new vscode.Range(start, position);
          return item;
        });
      }
    })
  );
}

function deactivate() {
  if (running) running.kill();
  if (panel) panel.dispose();
}

module.exports = { activate, deactivate };
