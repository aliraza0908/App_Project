const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");

const rules = fs.readFileSync(
  path.join(__dirname, "..", "..", "firestore.rules"),
  "utf8",
);

function ruleBlock(name) {
  const marker = `match /${name}/{`;
  const start = rules.indexOf(marker);
  assert.notEqual(start, -1, `Missing Firestore match block: ${name}`);
  const openingBrace = rules.indexOf(" {", start) + 1;
  assert.notEqual(openingBrace, 0, `Missing block body for: ${name}`);
  let depth = 0;
  for (let index = openingBrace; index < rules.length; index += 1) {
    if (rules[index] === "{") depth += 1;
    if (rules[index] === "}") depth -= 1;
    if (depth === 0) return rules.slice(start, index + 1);
  }
  assert.fail(`Unclosed Firestore match block: ${name}`);
}

test("only signed-in interview participants can read an interview", () => {
  const block = ruleBlock("interviews");
  assert.match(block, /allow read: if signedIn\(\)/);
  assert.match(block, /resource\.data\.companyId == request\.auth\.uid/);
  assert.match(block, /resource\.data\.studentId == request\.auth\.uid/);
  assert.doesNotMatch(block, /allow read: if signedIn\(\);/);
});

test("clients cannot bypass the server-side interview workflow", () => {
  const block = ruleBlock("interviews");
  assert.match(block, /allow create, update, delete: if false;/);
});

test("interview scheduling lock documents are never client-readable or writable", () => {
  const block = ruleBlock("interviewScheduleLocks");
  assert.match(block, /allow read, write: if false;/);
});
