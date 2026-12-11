import fs from 'node:fs';
import { spawnSync } from 'node:child_process';
const files = ['web/arena/index.html', 'web/open-city/index.html'];
for (const file of files) {
  const html = fs.readFileSync(file, 'utf8');
  if (!html.includes('<canvas') || !html.includes('</html>')) throw new Error(file + ': missing canvas or closing html');
  const scripts = html.split('<script>').slice(1).map(part => part.split('</script>')[0]);
  if (!scripts.length) throw new Error(file + ': no inline game script found');
  for (const [i, script] of scripts.entries()) {
    const tmp = '/tmp/game-' + Buffer.from(file).toString('hex') + '-' + i + '.js';
    fs.writeFileSync(tmp, script);
    const result = spawnSync('node', ['--check', tmp], { encoding: 'utf8' });
    if (result.status !== 0) throw new Error(file + ' script ' + i + ':\\n' + result.stderr);
  }
  console.log('PASS', file);
}
const arena = fs.readFileSync(files[0], 'utf8');
for (const token of ['data-k="jet"', 'data-k="fire"', 'data-k="grenade"', 'data-map="3"', 'SHOTGUN', 'SNIPER']) {
  if (!arena.includes(token)) throw new Error('Arena Strike missing feature marker: ' + token);
}
console.log('PASS Arena Strike feature markers');
