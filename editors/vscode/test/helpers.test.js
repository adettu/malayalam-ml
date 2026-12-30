const test = require("node:test");
const assert = require("node:assert/strict");
const { completionContext, matchingKeywords, escapeHtml } = require("../helpers");

test("English keyword aliases produce Malayalam completions", () => {
  assert.equal(matchingKeywords("def")[0][1], "നിർവചനം");
  assert.equal(matchingKeywords("fun")[0][1], "ഫലനം");
  assert.equal(matchingKeywords("int")[0][1], "പൂർണ്ണസംഖ്യ");
});

test("Malayalam prefixes are matched", () => {
  assert.equal(matchingKeywords("ഫല")[0][1], "ഫലനം");
  assert.equal(completionContext("നിർവചനം x = ശര"), "ശര");
});

test("Do not suggest keywords in strings or comments", () => {
  assert.equal(completionContext("നിർവചനം x = \"def"), null);
  assert.equal(completionContext("നിർവചനം x = 1 // def"), null);
  assert.equal(completionContext('നിർവചനം x = "escaped \\" text" def'), "def");
});

test("Output is escaped before insertion into HTML", () => {
  assert.equal(escapeHtml('<script>alert("x")</script>&'), "&lt;script&gt;alert(&quot;x&quot;)&lt;/script&gt;&amp;");
  assert.equal(escapeHtml("മലയാളം"), "മലയാളം");
});
