const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const {pathToFileURL} = require('node:url');
const {spawnSync} = require('node:child_process');

const chrome = [
  process.env.PROGRAMFILES && path.join(process.env.PROGRAMFILES, 'Google', 'Chrome', 'Application', 'chrome.exe'),
  process.env['PROGRAMFILES(X86)'] && path.join(process.env['PROGRAMFILES(X86)'], 'Google', 'Chrome', 'Application', 'chrome.exe'),
  '/usr/bin/google-chrome', '/usr/bin/chromium'
].find(executable => executable && fs.existsSync(executable));
assert.ok(chrome, 'Chrome/Chromium is required for the layout check');

const source = fs.readFileSync(path.join(__dirname, '..', 'public', 'index.html'), 'utf8');
const cls = (name, componentClasses) => ({
  name, componentGroup: componentClasses.length === 1 ? '{1}' : 'ℤ/2ℤ',
  componentClasses,
  localSystems: componentClasses.length === 1
    ? [{label:'自明',values:['1']}]
    : [{label:'符号',values:['1','-1']},{label:'自明',values:['1','1']}]
});
const data = {
  kind:'sp', n:2, q:5, group:'Sp_4(F_5)', characteristic:5, coverage:7,
  geometricClasses:[
    cls('(2,2)',['a₁（単位元）','a₂（非自明元）']),
    cls('(1,1,1,1)',['a₁（単位元）']),
    cls('(2,1,1)',['a₁（単位元）','a₂（非自明元）']),
    cls('(4)',['a₁（単位元）','a₂（非自明元）'])],
  series:[], leviCandidates:[],
  tables:[
    {key:'green',title:'Green',rows:['Q'],columns:['u'],values:[['1']],formulas:[['1']],numeric:[[1]],rowSeries:[1]},
    {key:'ic-values',title:'IC',rows:['X'],columns:['u'],values:[['1']],formulas:[['1']],numeric:[[1]],rowSeries:[1]},
    {key:'characters',title:'指標',rows:['χ'],columns:['u'],values:[['1']],formulas:[['1']],numeric:[[1]],rowSeries:[]}],
  derivations:{greenFromIC:[[1]],charactersFromGreen:[['1']],charactersFromIC:[['1']]}
};

const directory = fs.mkdtempSync(path.join(os.tmpdir(), 'springer-layout-'));
try {
  for (const width of [1280,390]) {
    const verification = `
      render(${JSON.stringify(data)});
      showResultTab('classes');
      const cards = [...document.querySelectorAll('#classes .subcard')];
      const target = cards.find(card => card.querySelector('h3').textContent.includes('(2,1,1)'));
      const wrapper = target.querySelector('.miniwrap');
      const minusOne = target.querySelector('tbody tr:first-child td:nth-of-type(2)');
      if (${width} === 390) wrapper.scrollLeft = wrapper.scrollWidth;
      const rect = element => element.getBoundingClientRect();
      const contained = cards.every(card => rect(card.querySelector('.miniwrap')).right <= rect(card).right + 1);
      const readable = minusOne.textContent === '-1' && rect(minusOne).left >= rect(wrapper).left - 1
        && rect(minusOne).right <= rect(wrapper).right + 1;
      const columns = new Set(cards.map(card => Math.round(rect(card).left))).size;
      const pass = contained && readable && (${width} === 390 || columns === 2);
      const output = document.createElement('output');
      output.id = 'layout-result';
      output.textContent = pass ? 'PASS' : JSON.stringify({contained,readable,columns,width:innerWidth});
      document.body.append(output);
    `;
    const fixture = path.join(directory, `sp4-${width}.html`);
    fs.writeFileSync(fixture, source.replace('</body>', `<script>${verification}</script></body>`));
    const profile = path.join(directory, `chrome-${width}`);
    const run = spawnSync(chrome, [
      '--headless=new','--disable-gpu','--no-sandbox','--no-first-run',
      `--user-data-dir=${profile}`,`--window-size=${width},900`,'--dump-dom',pathToFileURL(fixture).href
    ],{encoding:'utf8',timeout:45000,maxBuffer:5*1024*1024});
    if (run.error || run.status !== 0) throw Error(`Chrome failed: ${run.error || run.stderr}`);
    assert.match(run.stdout, /<output id="layout-result">PASS<\/output>/, `Sp₄ width ${width}: ${run.stdout.match(/<output id="layout-result">[^<]*/)?.[0] || run.stderr}`);
  }
  console.log('Sp₄ class cards: nontrivial local system visible at 1280px and 390px');
} finally {
  fs.rmSync(directory,{recursive:true,force:true});
}
