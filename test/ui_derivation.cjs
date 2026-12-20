const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');

const page = fs.readFileSync(path.join(__dirname, '..', 'public', 'index.html'), 'utf8');
const script = page.split('<script>')[1].split('</script>')[0];
const elements = new Map();
function element(id) {
  if (!elements.has(id)) elements.set(id, {
    id, value: id === 'group' ? 'gl' : '', innerHTML: '', textContent: '',
    children: [], listeners: {}, classList: {toggle() {}},
    addEventListener(name, callback) { this.listeners[name] = callback; }
  });
  return elements.get(id);
}
const context = vm.createContext({document: {getElementById: element}, console});
vm.runInContext(script, context);

const data = {
  q: 5,
  tables: [
    {key: 'green', rows: ['Q[(1,1,1)]', 'Q[(2,1)]', 'Q[(3)]'],
      columns: ['u(1,1,1)'], values: [['186'], ['-124'], ['96']],
      formulas: [['q³+2q²+2q+1'], ['-q³+1'], ['q³-q²+q+1']],
      numeric: [[186], [-124], [96]], rowSeries: [1,1,1]},
    {key: 'ic-values', rows: ['X̃[(1,1,1)]', 'X̃[(2,1)]', 'X̃[(3)]'],
      columns: ['u(1,1,1)'], values: [['125'], ['30'], ['1']],
      formulas: [['q³'], ['q²+q'], ['1']], numeric: [[125], [30], [1]], rowSeries: [1,1,1]},
    {key: 'characters', rows: ['χ[sign]', 'χ[standard]', 'χ[trivial]'],
      columns: ['u(1,1,1)'], values: [['125'], ['30'], ['1']],
      formulas: [['q³'], ['q²+q'], ['1']], numeric: [[125], [30], [1]], rowSeries: []}
  ],
  derivations: {
    greenFromIC: [[1,2,1], [0,0,0], [0,0,0]],
    charactersFromGreen: [['1/6','-1/2','1/3'], ['1/3','0','-1/3'], ['1/6','1/2','1/3']],
    charactersFromIC: [['1','0','0'], ['0','1','0'], ['0','0','1']]
  }
};
context.data = data;
vm.runInContext('result = data; selected = "green"; selectedCell = [0,0]; renderDerivation()', context);
const panel = element('cell-derivation');
assert.match(panel.innerHTML, /1\/6 × \(186\) − 1\/2 × \(-124\) \+ 1\/3 × \(96\) = <strong>125<\/strong>/);
assert.match(panel.innerHTML, /冪単既約指標の表のセル/);
assert.match(panel.innerHTML, /<details><summary>正規化 IC 跡関数/);

panel.listeners.change({target: {id: 'derived-character', value: '1'}});
assert.match(panel.innerHTML, /1\/3 × \(186\) − 1\/3 × \(96\) = <strong>30<\/strong>/);

panel.listeners.click({target: {closest: () => ({dataset: {openCharacter: '1', column: '0'}})}});
assert.match(element('cell-derivation').innerHTML, /χ\[standard\].*= 30/);

data.derivations.charactersFromGreen.forEach(row => {row[0] = '0';});
vm.runInContext('selected = "green"; selectedCell = [0,0]; renderDerivation()', context);
assert.match(panel.innerHTML, /係数は、表示している冪単既約指標の値ではすべて 0/);
console.log('Green → character UI derivation and navigation OK');
