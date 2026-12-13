import fs from 'node:fs';
import {execFileSync} from 'node:child_process';
const files=execFileSync('git',['ls-files','-z','--','lib/features','lib/shared','src'],{encoding:'utf8',maxBuffer:16000000}).split('\0').filter(f=>/\.(dart|jsx|tsx|css)$/.test(f)&&!f.endsWith('/vsp.css'));
const raw = /(?:fontSize:\s*\d|SizedBox\((?:height|width):\s*\d|EdgeInsets\.all\(\d|BorderRadius\.circular\(\d|Color\(0x[0-9A-F]{8}|(?:bg|text|border|from|to)-\[#[0-9A-F]{6}\]|font-family:\s*['"])/gi;
const scores=files.map(f=>[f,(fs.readFileSync(f,'utf8').match(raw)||[]).length]).sort((a,b)=>b[1]-a[1]);
const total=scores.reduce((a,row)=>a+row[1],0);
console.log('VSP inventory',files.length,'files,',scores.filter(s=>s[1]).length,'with local values,',total,'review points');
for(const [f,n] of scores) if(n) console.log('VSP_FILE',n,f);
if(process.env.GITHUB_STEP_SUMMARY)fs.appendFileSync(process.env.GITHUB_STEP_SUMMARY,
  '## VSP design inventory\n'+files.length+' files scanned. Review candidates, including artwork and intentional exceptions.\n\n| File | Matches |\n|---|---:|\n'+
  scores.map(([f,n])=>'| '+f+' | '+n+' |').join('\n')+'\n');
const base=process.env.VSP_BASE;
if(base && !/^0+$/.test(base)){
  const changes=execFileSync('git',['diff','--unified=0',base,'HEAD','--','lib/features','lib/shared','src'],{encoding:'utf8',maxBuffer:16000000});
  const added=changes.split('\n').filter(line=>/^\+[^+]/.test(line)&&/(?:0xff|#)(?:09090b|18181b|ccff00)\b/i.test(line));
  if(added.length)throw Error('Use VSP background, surface and accent aliases instead of legacy values');
}
