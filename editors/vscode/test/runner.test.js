const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const Module = require("node:module");

test("Run command passes the file path intact and renders Unicode output", { skip: process.platform === "win32", timeout: 5000 }, async () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "mlml-editor-test-"));
  const filename = path.join(dir, "my program.mlml");
  const executable = path.join(dir, "fake raco");
  fs.writeFileSync(filename, "നിർവചനം x = 25");
  fs.writeFileSync(executable, '#!/usr/bin/env node\n' +
    'const assert = require("node:assert/strict");\n' +
    'assert.deepEqual(process.argv.slice(2), ' +
    JSON.stringify(["mlml", "--show-values", "--", filename]) + ');\n' +
    'console.log("മലയാളം"); console.log(25); console.error("<diagnostic>");\n');
  fs.chmodSync(executable, 0o755);

  const commands = new Map();
  let html = "";
  let dispose;
  let complete;
  const completed = new Promise(resolve => { complete = resolve; });
  const webview = {
    get html() { return html; },
    set html(value) {
      html = value;
      if (value.includes("Execution completed") || value.includes("Execution failed") ||
          value.includes("Could not start Racket")) complete(value);
    }
  };
  const mock = {
    ViewColumn: { Beside: 2 },
    window: {
      activeTextEditor: { document: { languageId: "mlml", uri: { scheme: "file", fsPath: filename }, isDirty: false } },
      createWebviewPanel: () => ({
        webview,
        onDidDispose: callback => { dispose = callback; },
        dispose: () => dispose()
      }),
      showWarningMessage: message => assert.fail(message),
      showInformationMessage: message => assert.fail(message)
    },
    workspace: {
      isTrusted: true,
      getConfiguration: () => ({ get: () => executable })
    },
    commands: { registerCommand: (name, callback) => commands.set(name, callback) },
    languages: { registerCompletionItemProvider: () => ({ dispose() {} }) }
  };

  const originalLoad = Module._load;
  let extension;
  try {
    Module._load = function (name, ...args) {
      return name === "vscode" ? mock : originalLoad.call(this, name, ...args);
    };
    extension = require("../extension");
  } finally {
    Module._load = originalLoad;
  }

  try {
    extension.activate({ subscriptions: [] });
    await commands.get("mlml.run")();
    const result = await completed;
    assert.match(result, /Execution completed/);
    assert.match(result, /മലയാളം\n25/);
    assert.match(result, /&lt;diagnostic&gt;/);
    assert.doesNotMatch(result, /<diagnostic>/);
  } finally {
    extension.deactivate();
    fs.rmSync(dir, { recursive: true, force: true });
  }
});
