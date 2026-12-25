// Makes assets/demo.gif.  It runs the real `awake` against the stand-ins in fake-commands,
// so nothing about this Mac's sleep changes, and draws what the program printed.
//   node assets/source/demo.mjs <folder that holds node_modules/playwright> <folder with the fonts>
import { execFileSync } from 'node:child_process';
import { createRequire } from 'node:module';
import fs from 'node:fs'; import os from 'node:os'; import path from 'node:path';
const here = path.dirname(new URL(import.meta.url).pathname), repo = path.join(here, '../..');
const { chromium } = createRequire(path.join(process.argv[2], 'x.js'))('playwright');
const fonts = process.argv[3], tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'awake-demo-'));
const COLS = 41, bin = path.join(repo, 'bin/awake');
const env = { ...process.env, PATH: `${path.join(here, 'fake-commands')}:/usr/bin:/bin:/usr/sbin:/sbin`, AWAKE_STATE_DIR: path.join(tmp, 'state'), AWAKE_LAUNCH_AGENTS_DIR: path.join(tmp, 'agents') };
const run = (...a) => execFileSync('/bin/bash', [bin, ...a], { env, encoding: 'utf8' }).trimEnd();
const said = { 'awake 1': run('1') }; execFileSync('sleep', ['2']); said['awake status'] = run('status'); said['awake off'] = run('off');

// Wrap at the width of the window, between words.  "awake off" and the time each stay on one line.
const wide = (s) => [...new Intl.Segmenter('en', { granularity: 'grapheme' }).segment(s)].reduce((n, g) => n + (/\p{Extended_Pictographic}/u.test(g.segment) ? 2 : 1), 0);
const wrap = (text) => text.split('\n').flatMap((line) => { const out = []; let cur = ''; for (const w of line.split(/(?<= )/)) { if (wide((cur + w).trimEnd()) > COLS) { out.push(cur.trimEnd()); cur = ''; } cur += w; } return [...out, cur.trimEnd()]; });

const ROWS = 12, frames = [], hold = (state, ms) => frames.push({ ...state, ms });
const ease = (t) => 1 - (1 - t) ** 3;
// The sun goes from 0 (down) to 1 (up), and the lid from 0 (open) to 1 (closed).
let lines = [], sun = 0, lid = 0;
const show = (typing, ms) => hold({ lines: [...lines], typing, sun, lid }, ms);
const type = (cmd) => { show('', 700); for (let i = 1; i <= cmd.length; i++) show(cmd.slice(0, i), i === cmd.length ? 600 : 80); lines.push({ cmd }); };
const answer = (cmd) => lines.push(...wrap(said[cmd].replace(/awake off|\d [AP]M/g, (s) => s.replace(' ', '\u00a0'))).map((t) => ({ t })));
const steps = (n, set) => { for (let i = 1; i <= n; i++) { set(ease(i / n)); show('', 60); } };
const up = () => steps(14, (t) => { sun = t; }), down = () => steps(14, (t) => { sun = 1 - t; });
const close = () => steps(12, (t) => { lid = t; }), open = () => steps(12, (t) => { lid = 1 - t; });
const one = () => { type('awake 1'); answer('awake 1'); up(); show('', 2400); close(); show('', 2200); open(); type('awake status'); answer('awake status'); };
// The first frame is the one people see if they've turned moving pictures off, so start with the sun up and the lid closed.
one(); const poster = { lines: [...lines], typing: '', sun: 1, lid: 1 }; frames.length = 0; hold(poster, 2600); lid = 1; open();
type('awake off'); answer('awake off'); down(); show('', 2600); lines = []; one(); show('', 1200); close();

// The laptop stands on the top edge of the window.  Its lid folds down toward you, and the sun stays up behind it.
const SKY = 200, INK = '#1C2B2A', MIST = '#DCE3D3', SAGE = '#9CB8A6', PAPER = '#FAF3E3';
const laptop = (sun, lid) => {
  const cx = 420, w = 236, h = 128, d = 34, e = 11, f = 23, z = 9, y = SKY - d - e - 2, t = 8;
  const turn = lid * Math.PI / 2, top = y - h * Math.cos(turn) + (d - t) * Math.sin(turn), out = f * Math.sin(turn), x0 = cx - w / 2, x1 = cx + w / 2;
  const at = (p, fill, sw = 4) => `<path d="M${p.map((q) => q.map((n) => n.toFixed(1)).join(' ')).join('L')}z" fill="${fill}" stroke="${INK}" stroke-width="${sw}" stroke-linejoin="round"/>`;
  const back = top > y, k = (y - top) / h, cover = at([[x0, y], [x0 - out, top], [x1 + out, top], [x1, y]], MIST);
  const glass = at([[x0 + z, y], [x0 + z - out * .9, top + z * k], [x1 - z + out * .9, top + z * k], [x1 - z, y]], PAPER);
  const base = at([[x0, y], [x1, y], [x1 + f, y + d], [x1 + f, y + d + e], [x0 - f, y + d + e], [x0 - f, y + d]], MIST) + at([[x0 - f, y + d], [x1 + f, y + d], [x1 + f, y + d + e], [x0 - f, y + d + e]], SAGE);
  const keys = `<path d="M${x0 + 12} ${y + 8}H${x1 - 12}L${x1 - 2} ${y + 24}H${x0 + 2}z" fill="${INK}"/>`, notch = `<path d="M${cx - 17} ${y + d - 2}h34v8h-34z" fill="${INK}"/>`;
  const closed = lid > .999 ? at([[x0, y - t], [x1, y - t], [x1 + f, y + d - t], [x1 + f, y + d], [x0 - f, y + d], [x0 - f, y + d - t]], MIST) + `<path d="M${x0 - f} ${y + d - t}H${x1 + f}" stroke="${INK}" stroke-width="4"/>` : cover;
  return `<svg width="840" height="${SKY}"><clipPath id="c"><path d="M0 0H840V${y}H0z"/></clipPath>${back ? '' : cover + glass}<circle cx="${cx}" cy="${y + 2 + (1 - sun) * 84}" r="80" fill="#EDAC2E" clip-path="url(#c)"/>${base}${keys}${back ? closed : ''}${notch}</svg>`;
};

const face = (n, f, w) => `@font-face{font-family:${n};font-weight:${w};src:url(data:font/ttf;base64,${fs.readFileSync(path.join(fonts, f)).toString('base64')})}`;
const esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/ /g, '\u00a0');
const rows = Math.min(ROWS, Math.max(...frames.map((f) => f.lines.length + 1)));
const page = `<style>${face('M', 'SplineSansMono-400.ttf', 400)}${face('M', 'SplineSansMono-700.ttf', 700)}
*{margin:0;box-sizing:border-box}body{width:840px;background:#1F595F;overflow:hidden;position:relative;font:400 31px/43px M;color:#FAF1DE}
.sky{height:${SKY}px}.sky svg{display:block}
.win{position:relative;background:#153E44;height:${rows * 43 + 68}px;padding:32px 36px}.win div{height:43px;white-space:pre}.p{color:#9CB8A6}.c{color:#EDAC2E;font-weight:700}i{display:inline-block;width:18px;height:34px;background:#FAF1DE;vertical-align:-6px;margin-left:1px}</style>
<div class="sky"></div><div class="win"></div>`;
const b = await chromium.launch(), p = await b.newPage({ viewport: { width: 840, height: SKY + rows * 43 + 68 }, deviceScaleFactor: 2 });
await p.setContent(page); await p.evaluate(() => document.fonts.ready);
const list = [];
for (const [i, f] of frames.entries()) {
  const html = f.lines.slice(-(rows - 1)).map((l) => l.cmd ? `<div><span class="p">%</span> <span class="c">${esc(l.cmd)}</span></div>` : `<div>${esc(l.t) || '&nbsp;'}</div>`).join('') + `<div><span class="p">%</span> <span class="c">${esc(f.typing)}</span><i></i></div>`;
  await p.evaluate(([h, s]) => { document.querySelector('.win').innerHTML = h; document.querySelector('.sky').innerHTML = s; }, [html, laptop(f.sun, f.lid)]);
  const png = path.join(tmp, `${String(i).padStart(3, '0')}.png`); await p.screenshot({ path: png }); list.push(`file '${png}'`, `duration ${f.ms / 1000}`);
}
await b.close();
list.push(list.at(-2)); fs.writeFileSync(path.join(tmp, 'list.txt'), list.join('\n'));
execFileSync('ffmpeg', ['-y', '-v', 'error', '-f', 'concat', '-safe', '0', '-i', path.join(tmp, 'list.txt'), '-filter_complex', '[0:v]split[a][b];[a]palettegen=max_colors=48:stats_mode=full:reserve_transparent=1[p];[b][p]paletteuse=dither=none:diff_mode=rectangle', '-fps_mode', 'vfr', '-loop', '0', path.join(repo, 'assets/demo.gif')]);
console.log(frames.length, 'frames', frames.reduce((n, f) => n + f.ms, 0) / 1000, 's', Math.round(fs.statSync(path.join(repo, 'assets/demo.gif')).size / 1024), 'KB', tmp, JSON.stringify(said, null, 1));
