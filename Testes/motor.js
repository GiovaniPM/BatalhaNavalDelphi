// Roda o motor do HTML original com os mesmos cenários e compara com motor-delphi.txt
// uso: node motor.js <caminho do BatalhaNaval.html>
const fs = require('fs'), path = require('path');
const html = fs.readFileSync(process.argv[2], 'utf8');
const src = html.slice(html.indexOf('function mulberry'), html.indexOf('/* ===================== Som'));
const out = eval('let G;\n' + src + `
const lines = [];
for (let seed = 1; seed <= 60; seed++) for (const [li, level] of ['easy','normal','hard'].entries()) for (let i = 0; i < 8; i++) {
  const touch = !!(i & 1), big = !!(i & 2), salvo = !!(i & 4);
  const rng = mulberry(seed * 7919); fxr = mulberry(1);
  G = { rng, opts: { level, touch: touch ? 'yes' : 'no' } };
  const foe = makeBoard('foe', FLEETS[big ? 'big' : 'classic']), me = makeBoard('me', FLEETS[big ? 'big' : 'classic']);
  randomFleet(foe, rng, touch); G.par = rng() < 0.5 ? 0 : 1; randomFleet(me, rng, touch); G.me = me;
  let line = seed + ' ' + li + ' ' + i + ':';
  for (let c = 0; c < 100; c++) line += foe.occ[c] + ',' + me.occ[c] + ';';
  while (!allSunk(me)) { const cells = aiPick(salvo ? 3 : 1); if (!cells.length) break; for (const c of cells) { resolve(me, c); line += ' ' + c; } }
  if (!allSunk(me)) line += ' INCOMPLETA';
  lines.push(line);
}
lines;`);
const delphi = fs.readFileSync(path.join(__dirname, 'motor-delphi.txt'), 'utf8').replace(/^\ufeff/, '').trim().split(/\r?\n/);
let diff = 0;
out.forEach((l, i) => {
  if (l === delphi[i]) return;
  if (!diff) console.log('primeira diferença na linha', i + 1, '\nJS    ', l.slice(-200), '\nDelphi', (delphi[i] || '').slice(-200));
  diff++;
});
console.log(out.length, 'partidas no JS,', delphi.length, 'no Delphi,', diff, 'diferentes,', out.filter((l) => l.endsWith('INCOMPLETA')).length, 'incompletas');
