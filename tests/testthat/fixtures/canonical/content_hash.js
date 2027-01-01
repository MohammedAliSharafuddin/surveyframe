// tests/testthat/fixtures/canonical/content_hash.js
// The content fingerprint of JSON texts, from the function a shipped page
// uses: sframeContentHash() in SurveyBuilder, contentHash() on the verifier
// page. The functions are taken from the page at run time, so the code
// tested is the code shipped. Used by test-canonical-form.R.
// Usage: node content_hash.js <page.html> <texts.json> <out.json>
const fs = require('fs');
const [page, input, output] = process.argv.slice(2);
const html = fs.readFileSync(page, 'utf8');
globalThis.window = globalThis;
const cut = function (from, to) {
  const i = html.indexOf(from), j = html.indexOf(to, i);
  if (i < 0 || j < 0) throw new Error('not found in the page: ' + (i < 0 ? from : to));
  return html.slice(i, j);
};
const builder = html.indexOf('function sframeContentHash(') >= 0;
const shaFrom = html.indexOf('window.sha256pure=');
const sha = html.slice(html.lastIndexOf('(function(){', shaFrom), html.indexOf('})();', shaFrom) + 5);
const canon = cut('// sframe-canon:begin', '// sframe-canon:end');
const own = builder ?
  cut('function sframeHashSync(', '// The next version offered') +
  cut('function sframeContentHash(', '// What the builder remembers') +
  cut("var SFRAME_FORMAT='", '// A newer major format') + ';return sframeContentHash;' :
  cut('async function sha256hex(', '// A copy with hash.value emptied') +
  cut('function planRecords0(', '// sframe-receipt:begin') + ';return contentHash;';
const fingerprint = new Function(sha + canon + own)();
(async function () {
  const out = [];
  for (const t of JSON.parse(fs.readFileSync(input, 'utf8'))) out.push(await fingerprint(JSON.parse(t)));
  fs.writeFileSync(output, JSON.stringify(out), 'utf8');
})();
