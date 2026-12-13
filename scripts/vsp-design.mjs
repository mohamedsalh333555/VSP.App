import fs from 'node:fs';
import assert from 'node:assert/strict';
const read = file => fs.readFileSync(file,'utf8');
const t = JSON.parse(read('design/vsp.json'));
const mobile = fs.existsSync('lib/core/ui/tokens');
const admin = fs.existsSync('src/index.css');
function emit(file,value){
  if(process.argv.includes('--write')) fs.writeFileSync(file,value);
  else assert.equal(read(file),value,'Stale VSP output: '+file);
}
const entries = Object.entries;
if(mobile){
  const c=t.colors;
  const names={charcoal:c.background,surface:c.surface,mutedText:c.muted,action:c.accent,
    actionSoft:c.accent,actionMuted:c.accent,actionBorder:c.accent};
  const alpha={actionSoft:'1F',actionMuted:'33',actionBorder:'40'};
  const dart = "import 'package:flutter/painting.dart';\n\n"+
    '/// Common VSP interface foundations. No data or build flavor dependencies.\n'+
    'abstract final class VspFoundationPalette {\n'+entries(names).map(([key,value])=>
      '  static const '+key+' = Color(0x'+(alpha[key]||'FF')+value+');\n').join('')+'}\n';
  emit('lib/core/ui/tokens/vsp_foundation_palette.dart',dart);
  const base=read('lib/core/ui/tokens/vsp_design_tokens.dart');
  for(const family of Object.values(t.fonts)) assert(base.includes("'"+family+"'"));
  for(const name of ['charcoal','surface','action','mutedText']) assert(base.includes('VspFoundationPalette.'+name));
  const type='// Generated from design/vsp.json\nabstract final class VspTypeSize {\n'+
    entries(t.type).map(([name,size])=>'  static const double '+name+' = '+size+'.0;\n').join('')+'}\n';
  const geometry = [['VspSpace',t.space],['VspCorner',t.radius]].map(([name,values])=>
    '\nabstract final class '+name+' {\n'+entries(values).map(([key,v])=>
      '  static const double '+key+' = '+v+'.0;\n').join('')+'}\n').join('');
  emit('lib/core/ui/tokens/vsp_type_size.dart',type+geometry);
} else {
  const css = '/* Generated from design/vsp.json */\n:root {\n'+entries(t.colors).map(([key,hex])=>
    '  --vsp-'+key+': '+hex.match(/../g).map(v=>parseInt(v,16)).join(' ')+';\n').join('')+
    ['space','radius','type'].map(group=>entries(t[group]).map(([key,value])=>'  --vsp-'+group+'-'+key+': '+value+'px;\n').join('')).join('')+
    "  --vsp-font: '"+t.fonts.latin+"', '"+t.fonts.arabic+"', Arial, sans-serif;\n}\n"+
    Object.values(t.fonts).map(family=>entries({Regular:400,Medium:500,Bold:700}).map(([name,weight])=>{
      const path='/fonts/'+family+'-'+name+'.ttf';
      assert(fs.statSync('public'+path).size>10000);
      return "@font-face { font-family: '"+family+"'; font-weight: "+weight+"; font-style: normal; font-display: swap; src: url('"+path+"') format('truetype'); }\n";
    }).join('')).join('');
  emit(admin?'src/vsp.css':'src/app/vsp.css',css);
}
