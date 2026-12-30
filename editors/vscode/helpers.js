const keywords = [
  ["def", "നിർവചനം", "Value definition"],
  ["fun", "ഫലനം", "Function definition"],
  ["if", "എങ്കിൽ", "Conditional branch"],
  ["else", "അല്ലെങ്കിൽ", "Alternative branch"],
  ["true", "ശരി", "Boolean true"],
  ["false", "തെറ്റ്", "Boolean false"],
  ["int", "പൂർണ്ണസംഖ്യ", "Integer type"],
  ["bool", "ബൂലിയൻ", "Boolean type"],
  ["string", "വാക്യം", "String type"]
];

function completionContext(before) {
  let inString = false;
  for (let i = 0; i < before.length; i++) {
    const character = before[i];
    if (inString && character === "\\") {
      i++;
      continue;
    }
    if (!inString && before.startsWith("//", i)) return null;
    if (character === '"') inString = !inString;
  }
  if (inString) return null;
  return (before.match(/[A-Za-z0-9_\u0D00-\u0D7F]+$/u) || [""])[0];
}

function matchingKeywords(prefix) {
  const normalized = prefix.normalize("NFC");
  return keywords.filter(([alias, word]) =>
    alias.startsWith(normalized.toLowerCase()) || word.startsWith(normalized)
  );
}

function escapeHtml(value) {
  return String(value)
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;");
}

module.exports = { keywords, completionContext, matchingKeywords, escapeHtml };
