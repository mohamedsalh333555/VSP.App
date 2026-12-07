import { createHash } from 'node:crypto';
import { readFileSync, readdirSync } from 'node:fs';
import { resolve } from 'node:path';
import assert from 'node:assert/strict';

const digest = (root, file) =>
  createHash('sha256').update(readFileSync(resolve(root, file))).digest('hex');
const contract = JSON.parse(readFileSync(
  new URL('./mobile_design_contract.json', import.meta.url), 'utf8'));
const roots = process.argv.length > 2 ? process.argv.slice(2) : [process.cwd()];
const typographyOverrides = /\bfontFamily\s*:\s*(?!\s*(?:VSPDSTypography\.)?latinFont\b)|\bGoogleFonts\s*\./;
function checkTypography(dir) {
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    const path = resolve(dir, entry.name);
    if (entry.isDirectory()) checkTypography(path);
    if (entry.isFile() && entry.name.endsWith('.dart')) {
      assert(!typographyOverrides.test(readFileSync(path, 'utf8')),
        `Use the shared Poppins/Tajawal typography in ${path}`);
    }
  }
}
for (const root of roots) {
  checkTypography(resolve(root, 'lib'));
  for (const [path, expected] of Object.entries(contract)) {
    assert.equal(digest(root, path), expected, `Mobile design source drift: ${path}`);
  }
}
console.log(`PASS: ${Object.keys(contract).length} shared visual files in ${roots.length} checkout(s).`);
