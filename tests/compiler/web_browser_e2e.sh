#!/usr/bin/env bash
set -euo pipefail

seven=${1:-build/current-seven/bin/seven}
chrome=${CHROME_BIN:-$(command -v google-chrome || command -v chromium || command -v chromium-browser || true)}
if [[ -z "$chrome" ]]; then
  echo 'Chrome or Chromium is required for the WebAssembly browser test.' >&2
  exit 1
fi

work=$(mktemp -d)
# Chrome helpers can finish flushing the profile after the parent exits.
# Retry only transient filesystem errors and report a persistent cleanup failure.
cleanup_browser() {
  node -e 'require("node:fs").rmSync(process.argv[1], {
    recursive: true, force: true, maxRetries: 12, retryDelay: 100
  })' "$work"
}
trap cleanup_browser EXIT
"$seven" web build examples/frontend-counter/app.sev "$work/counter"

node --input-type=module - "$chrome" "$work" <<'JS'
import { spawn } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { once } from 'node:events';

const [, , chrome, work] = process.argv;

// Run in a same-origin parent frame so the generated page and loader stay intact.
async function checkCounter() {
  const page = document.querySelector('iframe').contentWindow;
  const deadline = performance.now() + 15000;
  while (!page.SevenWeb) {
    if (performance.now() > deadline) throw Error('SevenWeb did not initialize');
    await new Promise(resolve => setTimeout(resolve, 25));
  }
  const { instance, codigo } = page.SevenWeb;
  if (codigo !== 0 || !(instance instanceof page.WebAssembly.Instance) ||
      typeof instance.exports.seven_incrementa !== 'function') {
    throw Error('Invalid WebAssembly instance, start result or counter handler');
  }
  const value = page.document.querySelector('#seven-app .counter-value');
  const button = page.document.querySelector('#seven-app #incrementa');
  if (!button || !value || page.getComputedStyle(value).fontSize !== '64px') {
    throw Error('Missing counter elements or stylesheet');
  }
  function expectCount(expected) {
    const stored = page.localStorage.getItem('contador');
    if (value.innerText !== expected || stored !== expected) {
      throw Error(`Expected ${expected}, DOM=${value.innerText}, storage=${stored}`);
    }
  }
  expectCount('0');
  button.click();
  expectCount('1');
  button.click();
  expectCount('2');
  page.localStorage.setItem('contador', '41');
  button.click();
  expectCount('42');

  // Load the same runtime in the parent with a truncated module.
  try {
    await import('/seven-loader.mjs');
    throw Error('The loader accepted a truncated module');
  } catch (error) {
    if (!(error instanceof WebAssembly.CompileError) || window.SevenWeb) throw error;
  }
}

const files = new Map([
  ['/index.html', 'text/html'],
  ['/app.wasm', 'application/wasm'],
  ['/seven-loader.mjs', 'text/javascript'],
].map(([path, type]) => [path, [type, readFileSync(work + '/counter' + path)]]));
files.set('/bad/app.wasm', ['application/wasm', files.get('/app.wasm')[1].subarray(0, 7)]);
files.set('/bad/test.html', ['text/html', `<!doctype html><iframe src="/index.html"></iframe>
  <script>
    (${checkCounter})().then(
      () => fetch('/pass', {method: 'POST'}),
      error => fetch('/fail?' + encodeURIComponent(error.message), {method: 'POST'})
    );
  </script>`]);

const server = createServer();
server.listen(0, '127.0.0.1');
await once(server, 'listening');
const url = 'http://127.0.0.1:' + server.address().port;
let browser, timer;
try {
  await new Promise((resolve, reject) => {
    timer = setTimeout(() => reject(Error('Timed out waiting for Chrome')), 30000);
    server.on('request', (req, res) => {
      if (req.method === 'POST' && req.headers.origin === url) {
        res.writeHead(204).end();
        if (req.url === '/pass') resolve();
        else reject(Error(decodeURIComponent(req.url.split('?')[1] || 'Unexpected browser response')));
        return;
      }
      const file = files.get(req.url);
      if (!file) return res.writeHead(404).end();
      res.writeHead(200, { 'Content-Type': file[0] }).end(file[1]);
    });
    browser = spawn(chrome, [
      '--headless', '--disable-gpu', '--disable-dev-shm-usage', '--no-first-run',
      '--disable-background-networking', '--user-data-dir=' + work + '/profile', url + '/bad/test.html',
    ], {stdio: ['ignore', 'ignore', 'inherit']});
    browser.once('error', reject);
    browser.once('exit', (code, signal) => reject(Error('Chrome exited early: ' + (signal ?? code))));
  });
  console.log('Seven WebAssembly browser E2E passed (DOM, CSS, clicks and localStorage)');
} finally {
  clearTimeout(timer);
  server.close();
  server.closeAllConnections();
  if (browser?.pid && browser.exitCode === null && browser.signalCode === null) {
    const exited = once(browser, 'exit');
    browser.kill();
    await exited;
  }
}
JS
