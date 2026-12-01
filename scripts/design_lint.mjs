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
  // Annual shield art has a single production rendering boundary.
  // Model and token declarations may reference the canonical source; UI may not.
  const shieldSource = tokenFile ||
    relative === 'lib/data/models/team_gamification_models.dart' ||
    relative === 'lib/shared/widgets/shields/vsp_shield_badge.dart';
  const shieldCode = source.replace(/\/\*[\s\S]*?\*\//g, '').replace(/^\s*\/\/.*$/gm, '');
  if (!shieldSource && (
    /assets\/images\/(?:shields\/shield_|gamification\/shield_)/.test(shieldCode) ||
    /\bVSPDSGamificationAssets\s*\.\s*shield(?:Gold|Platinum|Silver|Diamond|Elite|Legendary|Immortal)\b/.test(shieldCode) ||
    /\b(?:Image\.asset|AssetImage)\s*\(\s*(?:[\w.]*[Tt]ier|[\w.]*[Ss]hield)\s*\.\s*assetPath\b/.test(shieldCode)
  )) violations.push(`${relative}: annual shield art must use VspShieldBadge`);
  if (!tokenFile && /\bColor\s*\(\s*0x[0-9a-f]+\s*\)|\bColor\.from(?:ARGB|RGBO)\s*\(/i.test(source)) violations.push(`${relative}: raw color`);
  if (!tokenFile && /\bColors\.(?:green|lightGreen|lime|teal)\b/.test(source)) violations.push(`${relative}: Material green`);
  if (/(?:25D366|22C55E|8BC402)/i.test(source)) violations.push(`${relative}: forbidden green`);
  const home = relative.startsWith('lib/features/player/widgets/home/') ||
    relative === 'lib/features/player/screens/player_home_screen.dart' ||
    relative === 'lib/shared/widgets/vsp_ambient_background.dart';
  if (!home && !tokenFile) {
    // Explicit decorative tokens must never escape the Home feature.
    const greenGlowToken = /\b(?:VSPColors\s*\.\s*(?:accentGlow|glassGlow|backgroundAura)|VSPDSColors\s*\.\s*glassGlow|VSPDSGradients\s*\.\s*backgroundAura)\b/;
    const greenColor = /\b(?:VSPColors\s*\.\s*(?:accent|primary|accentSoft|accentMuted|accentGlow|proAccent|proAccentSoft|glassGlow|borderAccent|glassBorderAccent|whatsApp)|VSPDSSemanticColors\s*\.\s*(?:accent|accentSoft|accentBorder)|VSPDSColors\s*\.\s*(?:voltGreen|voltGreenSoft|voltGreenMuted|voltGreenBorder|glassGlow|glassBorderAccent))\b/;
    // Ignore line/block comments; this is a targeted source guard, not a Dart AST parser.
    const code = source.replace(/\/\*[\s\S]*?\*\//g, '').replace(/^\s*\/\/.*$/gm, '');
    if (greenGlowToken.test(code)) violations.push(`${relative}: green glow token is Home-only`);
    // Match the entire call, including nested alpha methods and multiline gradients.
    for (const match of code.matchAll(/\b(?:BoxShadow|RadialGradient|VSPAmbientBackground)\s*\(/g)) {
      let depth = 1;
      let cursor = match.index + match[0].length;
      const begin = cursor;
      while (cursor < code.length && depth > 0) {
        if (code[cursor] === '(') depth++;
        if (code[cursor] === ')') depth--;
        cursor++;
      }
      const args = code.slice(begin, cursor - 1);
      if (match[0].startsWith('VSPAmbientBackground')) {
        if (/\bshow(?:Top|Bottom)Glow\s*:\s*(?!false\b|\s)\S/.test(args)) violations.push(`${relative}: ambient glow is Home-only`);
      } else if (greenColor.test(args)) {
        violations.push(`${relative}: green glow is Home-only`);
      }
    }
  }
}
if (violations.length) { console.error(violations.join('\n')); process.exit(1); }
console.log(`Design lint passed for ${files.length} production Dart files.`);
