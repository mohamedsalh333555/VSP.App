import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const appRoot = path.resolve(__dirname, '..');
const workspaceRoot = path.resolve(appRoot, '..');
const checkOnly = process.argv.includes('--check');

const canonicalPath = path.join(appRoot, 'design-tokens.json');
if (!fs.existsSync(canonicalPath)) {
  console.error(`ERROR: Canonical token file missing: ${canonicalPath}`);
  process.exit(1);
}
const canonical = JSON.parse(fs.readFileSync(canonicalPath, 'utf8'));
const payload = {
  version: canonical.version,
  colors: canonical.colors,
  typography: canonical.typography,
  spacing: canonical.spacing,
  radius: canonical.radius,
};

const allTargets = [
  {
    name: 'vsp_website',
    root: path.join(workspaceRoot, 'vsp_website'),
    files: [
      {
        rel: 'design-tokens.json',
        content: JSON.stringify(canonical, null, 2) + '\n',
      },
      {
        rel: path.join('src', 'styles', 'generated_tokens.ts'),
        content:
          `// AUTO-GENERATED FROM VSP.App/design-tokens.json — DO NOT EDIT MANUALLY\n` +
          `export const VSP_GENERATED_TOKENS = ${JSON.stringify(payload, null, 2)} as const;\n`,
      },
      {
        rel: path.join('src', 'styles', 'generated_tokens.css'),
        content:
          `/* AUTO-GENERATED FROM VSP.App/design-tokens.json — DO NOT EDIT MANUALLY */\n` +
          `:root {\n` +
          `  --vsp-color-background: ${canonical.colors.background};\n` +
          `  --vsp-color-surface: ${canonical.colors.surface};\n` +
          `  --vsp-color-surface-raised: ${canonical.colors.surfaceRaised};\n` +
          `  --vsp-color-surface-elevated: ${canonical.colors.surfaceElevated};\n` +
          `  --vsp-color-accent: ${canonical.colors.accent};\n` +
          `  --vsp-color-text-primary: ${canonical.colors.textPrimary};\n` +
          `  --vsp-color-text-secondary: ${canonical.colors.textSecondary};\n` +
          `  --vsp-color-text-muted: ${canonical.colors.textMuted};\n` +
          `  --vsp-color-border: ${canonical.colors.border};\n` +
          `}\n`,
      },
    ],
  },
  {
    name: 'vsp_admin_panel',
    root: path.join(workspaceRoot, 'vsp_admin_panel'),
    files: [
      {
        rel: 'design-tokens.json',
        content: JSON.stringify(canonical, null, 2) + '\n',
      },
      {
        rel: 'generated_tokens.json',
        content: JSON.stringify(payload, null, 2) + '\n',
      },
    ],
  },
];

// Single-consumer CI mode still checks every generated file for that consumer.
const args = process.argv.slice(2);
const targetArgs = args.filter((arg) => arg.startsWith('--target='));
const rootArgs = args.filter((arg) => arg.startsWith('--target-root='));
if (args.some((arg) => arg !== '--check' && !arg.startsWith('--target=') && !arg.startsWith('--target-root=')) ||
    targetArgs.length > 1 || rootArgs.length > 1 ||
    (rootArgs.length && !targetArgs.length)) {
  console.error('Invalid arguments: use --check [--target=NAME --target-root=PATH].');
  process.exit(1);
}
const requested = targetArgs[0]?.slice('--target='.length);
const override = rootArgs[0]?.slice('--target-root='.length);
if ((targetArgs.length && !requested) || (rootArgs.length && !override) ||
    (requested && !allTargets.some((target) => target.name === requested))) {
  console.error('Unknown or empty token sync target.');
  process.exit(1);
}
const targets = allTargets.filter((target) => !requested || target.name === requested)
  .map((target) => override ? { ...target, root: path.resolve(override) } : target);

let hasError = false;
const normalize = (s) => s.replace(/\r\n/g, '\n');

for (const target of targets) {
  if (!fs.existsSync(target.root)) {
    console.error(`ERROR: Required repository "${target.name}" not found at: ${target.root}`);
    hasError = true;
    continue;
  }
  for (const file of target.files) {
    const dest = path.join(target.root, file.rel);
    const parent = path.dirname(dest);
    if (!fs.existsSync(parent)) {
      console.error(`ERROR: Target directory missing for ${target.name}: ${parent}`);
      hasError = true;
      continue;
    }
    if (checkOnly) {
      if (!fs.existsSync(dest)) {
        console.error(`DRIFT: Missing generated file ${dest}`);
        hasError = true;
      } else if (normalize(fs.readFileSync(dest, 'utf8')) !== normalize(file.content)) {
        console.error(`DRIFT: Out-of-sync token file ${dest}`);
        hasError = true;
      }
    } else {
      fs.writeFileSync(dest, file.content, 'utf8');
      console.log(`Synced ${target.name}/${file.rel}`);
    }
  }
}

if (hasError) {
  console.error('Design token sync/check FAILED.');
  process.exit(1);
}

console.log(
  checkOnly
    ? `CI Guard PASSED: ${targets.map((target) => target.name).join(', ')} in sync with VSP.App/design-tokens.json.`
    : `Successfully synced canonical design tokens to ${targets.map((target) => target.name).join(', ')}.`
);
