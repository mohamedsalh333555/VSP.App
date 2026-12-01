import { test } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

test('canonical sync checks all consumers, rejects drift, missing files and unknown targets', () => {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'vsp-token-sync-'));
  try {
    const app = path.join(root, 'VSP.App');
    const script = path.join(app, 'scripts/sync_design_tokens.mjs');
    fs.mkdirSync(path.dirname(script), { recursive: true });
    fs.copyFileSync(fileURLToPath(new URL('./sync_design_tokens.mjs', import.meta.url)), script);
    fs.copyFileSync(fileURLToPath(new URL('../design-tokens.json', import.meta.url)), path.join(app, 'design-tokens.json'));
    const admin = path.join(root, 'vsp_admin_panel');
    const web = path.join(root, 'vsp_website');
    fs.mkdirSync(admin, { recursive: true });
    fs.mkdirSync(path.join(web, 'src/styles'), { recursive: true });
    function run(args, code, diagnostic) {
      const result = spawnSync(process.execPath, [script, ...args], { encoding: 'utf8' });
      assert.ifError(result.error);
      assert.equal(result.signal, null);
      assert.equal(result.status, code, result.stdout + result.stderr);
      if (diagnostic) assert.ok(result.stderr.includes(diagnostic), result.stderr);
    }
    run([], 0);
    run(['--check'], 0);
    for (const [name, dir, files] of [
      ['vsp_admin_panel', admin, ['design-tokens.json','generated_tokens.json']],
      ['vsp_website', web, ['design-tokens.json','src/styles/generated_tokens.ts','src/styles/generated_tokens.css']],
    ]) {
      const args = ['--check', '--target=' + name, '--target-root=' + dir];
      run(args, 0);
      for (const file of files) {
        const target = path.join(dir, file);
        const original = fs.readFileSync(target);
        fs.appendFileSync(target, '\nDRIFT\n');
        run(args, 1, 'Out-of-sync token file');
        run(['--check'], 1, 'Out-of-sync token file');
        fs.unlinkSync(target);
        run(args, 1, 'Missing generated file');
        fs.writeFileSync(target, original);
        run(args, 0);
      }
    }
    run(['--check', '--target=unknown'], 1, 'Unknown or empty');
    run(['--check', '--target='], 1, 'Unknown or empty');
    run(['--check', '--target-root=' + admin], 1, 'Invalid arguments');
    run(['--check', '--target=vsp_admin_panel', '--target-root=' + path.join(root, 'missing')], 1, 'Required repository');
  } finally {
    fs.rmSync(root, { recursive: true, force: true });
  }
});
