import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import test from 'node:test';

const repo = fileURLToPath(new URL('..', import.meta.url));

test('design guard rejects colors, non-home glow, kit reuse, and later padding literals', () => {
  const copy = fs.mkdtempSync(path.join(os.tmpdir(), 'vsp-design-'));
  try {
    for (const dir of ['features', 'shared/widgets', 'core/ui']) {
      fs.cpSync(path.join(repo, 'lib', dir), path.join(copy, 'lib', dir), {
        recursive: true,
      });
    }
    const script = 'vsp_design_inventory.mjs';
    // Keep the script in the same relative directory as in the repository.
    const scripts = path.join(copy, 'scripts');
    fs.mkdirSync(scripts);
    const entry = path.join(scripts, script);
    fs.copyFileSync(path.join(repo, 'scripts', script), entry);
    const check = () => spawnSync(process.execPath, [entry, '--check'], { encoding: 'utf8' });
    const clean = check();
    assert.equal(clean.status, 0, clean.stderr);

    fs.appendFileSync(path.join(copy, 'lib/features/owner/screens/owner_account_management_screen.dart'),
      '\nconst padding = EdgeInsets.only(left: VSPDSSpacing.xs, right: 11);\n');
    fs.appendFileSync(path.join(copy, 'lib/features/player/screens/tournament_registration_success_screen.dart'),
      '\nconst glow = VSPColors.backgroundAura;\nconst ink = Color(0xFFAAAAAA);\n' +
      'const kit = VSPDSKitColors.greenShirtSwatch;\n');
    const dirty = check();
    assert.equal(dirty.status, 1);
    for (const rule of ['literalSpacing', 'homeGlow', 'rawColor', 'kitColorOutsidePicker']) {
      assert.match(dirty.stderr, new RegExp(rule));
    }
  } finally {
    fs.rmSync(copy, { recursive: true, force: true });
  }
});
