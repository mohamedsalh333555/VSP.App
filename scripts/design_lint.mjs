import fs from 'node:fs';
import path from 'node:path';

const root = path.resolve(import.meta.dirname, '..');
function walk(dir) {
  return fs.readdirSync(dir, { withFileTypes: true }).flatMap((entry) => {
    const absolute = path.join(dir, entry.name);
    return entry.isDirectory() ? walk(absolute) : [absolute];
  });
}
const violations = [];
const files = walk(path.join(root, 'lib')).filter((file) => file.endsWith('.dart'));
for (const file of files) {
  const relative = path.relative(root, file).replaceAll('\\', '/');
  const source = fs.readFileSync(file, 'utf8');
  const tokenFile = relative.startsWith('lib/core/ui/tokens/');
  if (!tokenFile && /\bColor\s*\(\s*0x[0-9a-f]+\s*\)|\bColor\.from(?:ARGB|RGBO)\s*\(/i.test(source)) violations.push(`${relative}: raw color`);
  if (!tokenFile && /\bColors\.(?:green|lightGreen|lime|teal)\b/.test(source)) violations.push(`${relative}: Material green`);
  if (/(?:25D366|22C55E|8BC402)/i.test(source)) violations.push(`${relative}: forbidden green`);
  const home = relative.includes('/player/widgets/home/') || relative.endsWith('/player_home_screen.dart') || relative.endsWith('/vsp_ambient_background.dart');
  if (!home) {
    const lines = source.split('\n');
    for (let i = 0; i < lines.length; i += 1) {
      if (lines[i].includes('BoxShadow(') && /color:\s*(?:VSPColors\.(?:accent|accentGlow|proAccent)|VSPDSSemanticColors\.accent)/.test(lines.slice(i, i + 6).join('\n'))) violations.push(`${relative}:${i + 1}: green glow is Home-only`);
    }
  }
}
if (violations.length) { console.error(violations.join('\n')); process.exit(1); }
console.log(`Design lint passed for ${files.length} production Dart files.`);
