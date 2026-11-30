import { test } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const script = "design_lint.mjs";
const sourceScript = fileURLToPath(new URL('./' + script, import.meta.url));
const cases = [
  [
    "lib/features/player/screens/sample.dart",
    "final color = Color(0xFF123456);",
    false,
    "raw color"
  ],
  [
    "lib/features/owner/screens/sample.dart",
    "final color = Colors.green;",
    false,
    "Material green"
  ],
  [
    "lib/features/owner/screens/sample.dart",
    "final shadow = BoxShadow(\ncolor: VSPColors.accent,\n);",
    false,
    "Home-only"
  ],
  [
    "lib/features/player/screens/sample.dart",
    "final color = VSPDSSemanticColors.textPrimary;",
    true,
    ""
  ],
  [
    "lib/features/player/widgets/home/sample.dart",
    "final shadow = BoxShadow(\ncolor: VSPColors.accent,\n);",
    true,
    ""
  ]
];
for (const [file, source, allowed, diagnostic] of cases) {
  test((allowed ? 'accepts ' : 'rejects ') + file + ': ' + source, () => {
    const root = fs.mkdtempSync(path.join(os.tmpdir(), 'vsp-design-lint-'));
    try {
      const dest = path.join(root, 'scripts', script);
      fs.mkdirSync(path.dirname(dest), { recursive: true });
      fs.copyFileSync(sourceScript, dest);
      const target = path.join(root, file);
      fs.mkdirSync(path.dirname(target), { recursive: true });
      fs.writeFileSync(target, source);
      
      const result = spawnSync(process.execPath, [dest], { encoding: 'utf8' });
      assert.ifError(result.error);
      assert.equal(result.signal, null);
      assert.equal(result.status, allowed ? 0 : 1, result.stdout + result.stderr);
      if (!allowed) assert.ok(result.stderr.includes(diagnostic), result.stderr);
    } finally {
      fs.rmSync(root, { recursive: true, force: true });
    }
  });
}
