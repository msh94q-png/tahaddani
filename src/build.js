// Merges the questions in index.html (first run) or questions.json with src/catN.txt
// into questions.json, and keeps only category metadata in index.html.
const fs = require('fs'), path = require('path');
const root = path.join(__dirname, '..');
const htmlPath = path.join(root, 'index.html'), jsonPath = path.join(root, 'questions.json');
let html = fs.readFileSync(htmlPath, 'utf8');
const start = html.indexOf('const CATS=['), end = html.indexOf('\n];', start) + 3;
const cats = eval(html.slice(start + 'const CATS='.length, end - 1));
let all = cats.map(c => (c.q || []).map(([q, o]) => ({ q, o })));
if (fs.existsSync(jsonPath)) for (const r of JSON.parse(fs.readFileSync(jsonPath, 'utf8'))) (all[r.c] ||= []).push({ q: r.q, o: r.o });
const problems = [];
cats.forEach((c, i) => {
  const f = path.join(__dirname, `cat${i}.txt`);
  if (!fs.existsSync(f)) return;
  fs.readFileSync(f, 'utf8').split(/\r?\n/).map(l => l.trim()).filter(Boolean).forEach((l, n) => {
    const p = l.split('|').map(s => s.trim());
    if (p.length !== 5 || p.some(s => !s) || new Set(p.slice(1)).size !== 4) problems.push(`cat${i}.txt:${n + 1} ${l}`);
    else all[i].push({ q: p[0], o: p.slice(1) });
  });
});
const rows = [];
all.forEach((list, c) => { const seen = new Set(); for (const r of list) if (!seen.has(r.q)) { seen.add(r.q); rows.push({ c, q: r.q, o: r.o }); } });
fs.writeFileSync(jsonPath, '[\n' + rows.map(r => JSON.stringify(r)).join(',\n') + '\n]\n');
const meta = 'const CATS=[\n' + cats.map(c => `{t:${JSON.stringify(c.t)},c:${JSON.stringify(c.c)}${c.free ? ',free:true' : ''},q:[]}`).join(',\n') + '\n];';
html = html.slice(0, start) + meta + html.slice(end);
fs.writeFileSync(htmlPath, html);
console.log(cats.map((c, i) => `${c.t}: ${rows.filter(r => r.c === i).length}`).join('\n'));
if (problems.length) console.log('PROBLEMS:\n' + problems.join('\n'));
