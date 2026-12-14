import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('..', import.meta.url));
const roots = ['lib/features', 'lib/shared/widgets', 'lib/core/ui'];
const rules = {
  popupSurface: /\b(?:AlertDialog|Dialog|CupertinoAlertDialog)\s*\(/g,
  modalEntry: /\b(?:showDialog|showModalBottomSheet|showGeneralDialog)\s*(?:<[^>]+>)?\s*\(/g,
  rawColor: /\b(?:Color\s*\(\s*0x[\da-f]+|Color\.from(?:ARGB|RGBO)\s*\(|Colors\.(?:green|lightGreen|lime|teal)\b)/gi,
  literalRadius: /\b(?:BorderRadius\.circular|Radius\.circular)\s*\(\s*\d+(?:\.\d+)?\s*\)/g,
  literalSpacing: /\bEdgeInsets\.(?:all|only|symmetric|fromLTRB)\s*\(\s*(?:[a-z]+\s*:\s*)?-?\d+/g,
  literalTypeSize: /\bfontSize\s*:\s*\d+(?:\.\d+)?\b/g,
};
const files = roots.flatMap((dir) => fs.readdirSync(path.join(root, dir), {
  withFileTypes: true,
  recursive: true,
}).filter((entry) => entry.isFile() && entry.name.endsWith('.dart'))
  .map((entry) => path.join(entry.parentPath, entry.name))
  .filter((file) => !file.startsWith(path.join(root, 'lib/core/ui/tokens') + path.sep)));
const findings = [];
for (const file of files) {
  const relative = path.relative(root, file);
  const source = fs.readFileSync(file, 'utf8')
    .replace(/\/\*[\s\S]*?\*\//g, (comment) => comment.replace(/[^\n]/g, ' '))
    .replace(/^\s*\/\/.*$/gm, '');
  for (const [kind, expression] of Object.entries(rules)) {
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
if (process.argv.includes('--summary')) {
  console.log(JSON.stringify({ filesScanned: report.filesScanned, totals }, null, 2));
} else {
  console.log(JSON.stringify(report, null, 2));
}
