// Makes assets/demo.gif.  It runs the real `awake` against the stand-ins in fake-commands,
// so nothing about this Mac's sleep changes, and draws what the program printed.
//   node assets/source/demo.mjs <folder that holds node_modules/playwright> <folder with the fonts>
import { execFileSync } from 'node:child_process';
import { createRequire } from 'node:module';
import fs from 'node:fs'; import os from 'node:os'; import path from 'node:path';
const here = path.dirname(new URL(import.meta.url).pathname), repo = path.join(here, '../..');
const { chromium } = createRequire(path.join(process.argv[2], 'x.js'))('playwright');
const fonts = process.argv[3], tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'awake-demo-'));
const COLS = 38, bin = path.join(repo, 'bin/awake');
const env = { ...process.env, PATH: `${path.join(here, 'fake-commands')}:/usr/bin:/bin:/usr/sbin:/sbin`, AWAKE_STATE_DIR: path.join(tmp, 'state'), AWAKE_LAUNCH_AGENTS_DIR: path.join(tmp, 'agents') };
const run = (...a) => execFileSync('/bin/bash', [bin, ...a], { env, encoding: 'utf8' }).trimEnd();
const said = { 'awake 1': run('1') }; execFileSync('sleep', ['2']); said['awake status'] = run('status'); said['awake off'] = run('off');

// Wrap at the width of the window, between words.  "awake off" and the time each stay on one line.
const wide = (s) => [...new Intl.Segmenter('en', { granularity: 'grapheme' }).segment(s)].reduce((n, g) => n + (/\p{Extended_Pictographic}/u.test(g.segment) ? 2 : 1), 0);
const wrap = (text) => text.split('\n').flatMap((line) => { const out = []; let cur = ''; for (const w of line.split(/(?<= )/)) { if (wide((cur + w).trimEnd()) > COLS) { out.push(cur.trimEnd()); cur = ''; } cur += w; } return [...out, cur.trimEnd()]; });

const frames = [], hold = (state, ms) => frames.push({ ...state, ms });
const ease = (t) => 1 - (1 - t) ** 3;
let lines = [], sun = 0;
const show = (typing, ms) => hold({ lines: [...lines], typing, sun }, ms);
const type = (cmd) => { show('', 700); for (let i = 1; i <= cmd.length; i++) show(cmd.slice(0, i), i === cmd.length ? 600 : 80); lines.push({ cmd }); };
const answer = (cmd) => lines.push(...wrap(said[cmd].replace(/awake off|\d [AP]M/g, (s) => s.replace(' ', '\u00a0'))).map((t) => ({ t })));
const move = (to) => { const from = sun, n = 14; for (let i = 1; i <= n; i++) { sun = from + (to - from) * ease(i / n); show('', 60); } };
const one = () => { type('awake 1'); answer('awake 1'); move(1); show('', 2200); type('awake status'); answer('awake status'); };
// The first frame is the one people see if they've turned moving pictures off, so start with the sun up.
one(); const poster = { lines: [...lines], typing: '', sun: 1 }; frames.length = 0; hold(poster, 3000);
type('awake off'); answer('awake off'); move(0); show('', 2600); lines = []; one(); 

const face = (n, f, w) => `@font-face{font-family:${n};font-weight:${w};src:url(data:font/ttf;base64,${fs.readFileSync(path.join(fonts, f)).toString('base64')})}`;
const esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/ /g, '\u00a0');
const rows = Math.max(...frames.map((f) => f.lines.length + 1));
const page = `<style>${face('M', 'SplineSansMono-400.ttf', 400)}${face('M', 'SplineSansMono-700.ttf', 700)}
*{margin:0;box-sizing:border-box}body{width:840px;background:#1F595F;overflow:hidden;position:relative;font:400 33px/44px M;color:#FAF1DE}
.sky{height:150px}.sun{position:absolute;left:560px;width:236px;height:236px;border-radius:50%;background:#EDAC2E}
.win{position:relative;background:#153E44;height:${rows * 44 + 68}px;padding:32px 36px}.win div{height:44px;white-space:pre}.p{color:#9CB8A6}.c{color:#EDAC2E;font-weight:700}i{display:inline-block;width:19px;height:36px;background:#FAF1DE;vertical-align:-6px;margin-left:1px}</style>
<div class="sun"></div><div class="sky"></div><div class="win"></div>`;
const b = await chromium.launch(), p = await b.newPage({ viewport: { width: 840, height: 150 + rows * 44 + 68 }, deviceScaleFactor: 2 });
await p.setContent(page); await p.evaluate(() => document.fonts.ready);
const list = [];
for (const [i, f] of frames.entries()) {
  const html = f.lines.map((l) => l.cmd ? `<div><span class="p">%</span> <span class="c">${esc(l.cmd)}</span></div>` : `<div>${esc(l.t) || '&nbsp;'}</div>`).join('') + `<div><span class="p">%</span> <span class="c">${esc(f.typing)}</span><i></i></div>`;
  await p.evaluate(([h, s]) => { document.querySelector('.win').innerHTML = h; document.querySelector('.sun').style.top = `${156 - s * 134}px`; }, [html, f.sun]);
  const png = path.join(tmp, `${String(i).padStart(3, '0')}.png`); await p.screenshot({ path: png }); list.push(`file '${png}'`, `duration ${f.ms / 1000}`);
}
await b.close();
list.push(list.at(-2)); fs.writeFileSync(path.join(tmp, 'list.txt'), list.join('\n'));
execFileSync('ffmpeg', ['-y', '-v', 'error', '-f', 'concat', '-safe', '0', '-i', path.join(tmp, 'list.txt'), '-filter_complex', '[0:v]split[a][b];[a]palettegen=max_colors=48:stats_mode=full:reserve_transparent=1[p];[b][p]paletteuse=dither=none:diff_mode=rectangle', '-fps_mode', 'vfr', '-loop', '0', path.join(repo, 'assets/demo.gif')]);
console.log(frames.length, 'frames', frames.reduce((n, f) => n + f.ms, 0) / 1000, 's', Math.round(fs.statSync(path.join(repo, 'assets/demo.gif')).size / 1024), 'KB', tmp, JSON.stringify(said, null, 1));
