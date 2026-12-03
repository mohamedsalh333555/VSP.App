import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('..', import.meta.url));
// Borrowed feature code is inventoried, not approved. Only verified patterns
// are added to the enforced scope after migrating their style literals.
const guarded = new Set([
  'lib/features/player/screens/all_stadiums_screen.dart',
  'lib/features/player/screens/booking_success_screen.dart',
  'lib/features/player/screens/challenge_select_team_screen.dart',
  'lib/features/owner/widgets/bookings/owner_bookings_filter_bar.dart',
  'lib/features/owner/widgets/bookings/owner_time_slot_row.dart',
  'lib/shared/widgets/vsp_segmented_tabs.dart',
  'lib/shared/widgets/vsp_surface_style.dart',
  'lib/shared/widgets/vsp_horizontal_card_rail.dart',
  'lib/shared/widgets/shields/vsp_shield_badge.dart',
  'lib/features/player/widgets/booking/booking_slot_card.dart',
  'lib/features/player/widgets/my_team/team_stats_header.dart',
  'lib/features/owner/widgets/dashboard/owner_operational_finance_card.dart',
  'lib/features/owner/screens/owner_account_management_screen.dart',
]);
const roots = ['lib/features', 'lib/shared/widgets', 'lib/core/ui'];
const homeGlow = new Set([
  'lib/features/player/screens/player_home_screen.dart',
  'lib/features/owner/screens/owner_main_screen.dart',
  // Implementation, not a permitted call site.
  'lib/shared/widgets/vsp_ambient_background.dart',
]);
const rules = {
  rawColor: /\b(?:Color\s*\(\s*0x[\da-f]+|Color\.from(?:ARGB|RGBO)\s*\(|Colors\.(?:green|lightGreen|lime|teal)\b)/gi,
  literalRadius: /\b(?:BorderRadius\.circular|Radius\.circular)\s*\(\s*\d+(?:\.\d+)?\s*\)/g,
  // Inspect every direct argument, not just the argument after the opening
  // parenthesis. Nested calculations remain outside this lexical inventory.
  literalSpacing: /\bEdgeInsets(?:Directional)?\.(?:all|only|symmetric|fromLTRB|fromSTEB)\s*\([^()]*?(?:[(,]\s*|(?<=\()\s*)(?:[a-zA-Z]+\s*:\s*)?-?(?:\d+(?:\.\d+)?|\.\d+)\s*(?=[,)])/g,
  kitColorOutsidePicker: /\bVSPDSKitColors\./g,
  homeGlow: /\b(?:VSPAmbientBackground\s*\(|VSPColors\.(?:accentGlow|backgroundAura|glassGlow)\b)/g,
  literalTypeSize: /\bfontSize\s*:\s*\d+(?:\.\d+)?\b/g,
};
const files = roots.flatMap((dir) => fs.readdirSync(path.join(root, dir), {
  withFileTypes: true,
  recursive: true,
}).filter((entry) => entry.isFile() && entry.name.endsWith('.dart'))
  .map((entry) => path.join(entry.parentPath, entry.name))
  .filter((file) => !file.startsWith(path.join(root, 'lib/core/ui/tokens') + path.sep)));
const findings = [];
const checkedFiles = new Set();
for (const file of files) {
  const relative = path.relative(root, file).split(path.sep).join('/');
  checkedFiles.add(relative);
  const source = fs.readFileSync(file, 'utf8')
    .replace(/\/\*[\s\S]*?\*\//g, (comment) => comment.replace(/[^\n]/g, ' '))
    .replace(/^\s*\/\/.*$/gm, '');
  for (const [kind, expression] of Object.entries(rules)) {
    if (kind === 'homeGlow' && homeGlow.has(relative)) continue;
    if (kind === 'kitColorOutsidePicker' &&
        relative === 'lib/features/owner/widgets/tournament/tournament_manual_team_options_section.dart') continue;
    for (const match of source.matchAll(expression)) {
      findings.push({
        file: relative,
        kind,
        line: source.slice(0, match.index).split('\n').length,
      });
    }
  }
}
findings.sort((a, b) => a.file.localeCompare(b.file) || a.line - b.line);
const totals = Object.fromEntries(Object.keys(rules).map((kind) => {
  const rows = findings.filter((row) => row.kind === kind);
  return [kind, { matches: rows.length, files: new Set(rows.map((row) => row.file)).size }];
}));
const report = { filesScanned: files.length, totals, findings };
if (process.argv.includes('--check')) {
  const missing = [...guarded].filter((file) => !checkedFiles.has(file));
  const appWideRules = new Set(['rawColor', 'homeGlow', 'kitColorOutsidePicker']);
  const violations = findings.filter(({ file, kind }) => guarded.has(file) || appWideRules.has(kind));
  for (const file of missing) console.error(`Design scope file missing: ${file}`);
  for (const { file, line, kind } of violations) {
    console.error(`${file}:${line}: use a central token instead of ${kind}`);
  }
  if (missing.length || violations.length) {
    process.exitCode = 1;
  } else {
    console.log(`VSP design regression check passed for ${guarded.size} patterns and ${appWideRules.size} app-wide rules.`);
  }
} else if (process.argv.includes('--summary')) {
  console.log(JSON.stringify({ filesScanned: report.filesScanned, totals }, null, 2));
} else {
  console.log(JSON.stringify(report, null, 2));
}
