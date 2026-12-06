import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import assert from 'node:assert/strict';

const digest = (root, file) =>
  createHash('sha256').update(readFileSync(resolve(root, file))).digest('hex');
const contract = JSON.parse(readFileSync(
  new URL('./mobile_design_contract.json', import.meta.url), 'utf8'));
const roots = process.argv.length > 2 ? process.argv.slice(2) : [process.cwd()];
for (const root of roots) {
  for (const [path, expected] of Object.entries(contract)) {
    assert.equal(digest(root, path), expected, `Mobile design source drift: ${path}`);
  }
}
console.log(`PASS: ${Object.keys(contract).length} shared visual files in ${roots.length} checkout(s).`);
