#!/usr/bin/env node
// Static-host evidence for ticket 0021.
//
// Ticket 0010's harness serves `build/web` with a **rewriting** server: an
// unknown path is answered with `index.html`, which is exactly what GitHub Pages
// does not do. Running a fallback against that server proves nothing, because
// the fallback is never reached.
//
// This serves the same `build/web` the way a static host does — a request for a
// path that is not a file is answered with `404.html` and HTTP 404 — and then
// loads deep links through it in headless Chrome over the DevTools Protocol. The
// app that ends up on screen got there through `404.html`, and the checks below
// assert the address bar, the tab title and the rendered text of the result.
//
// It is deliberately strict about not being that other server:
//   * a 200 for an unknown path is a FAIL, not a pass, so this can never
//     silently degrade into the rewriting harness and look green;
//   * the served file is read back from `build/web`, so it is the artifact that
//     would be published, not a copy under `web/`.
//
// It is evidence for the *mechanism* and not for the deployment: that a
// published 404.html is what Pages serves for these paths, and that the
// repository's Pages settings allow it, is only knowable after a real deploy.
// `app/README.md` says which of the ticket's criteria that leaves open.
//
// Usage: node tool/verify_static_host_fallback.mjs [buildDir] [port]

import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawn } from 'node:child_process';

const here = path.dirname(fileURLToPath(import.meta.url));
const buildDir = path.resolve(process.argv[2] ?? `${here}/../build/web`);
const port = Number(process.argv[3] ?? 8911);
const CHROME =
  process.env.CHROME_PATH ??
  '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

// ---------------------------------------------------------------- static host
const MIME = {
  '.html': 'text/html',
  '.js': 'text/javascript',
  '.mjs': 'text/javascript',
  '.css': 'text/css',
  '.json': 'application/json',
  '.wasm': 'application/wasm',
  '.png': 'image/png',
  '.otf': 'font/otf',
  '.ttf': 'font/ttf',
};

/**
 * Serves the build the way a static host does, with no rewrite rule: the file
 * that exists, the `index.html` of a directory that exists, or `404.html` with a
 * 404. This is the behaviour under test, so it is asserted rather than trusted —
 * `served` records every answer and the checks below read it back.
 *
 * The directory rule matters: the app's entry point is a directory request
 * (`/`), and a server that 404'd it would make this harness fail for a reason
 * that has nothing to do with the fallback.
 */
const served = [];
function serve() {
  const server = http.createServer((req, res) => {
    const urlPath = decodeURIComponent(req.url.split('?')[0]);
    const candidate = path.join(buildDir, urlPath);

    let file = null;
    if (urlPath === '/' || urlPath.endsWith('/')) {
      file = path.join(candidate, 'index.html');
    } else if (fs.existsSync(candidate) && fs.statSync(candidate).isFile()) {
      file = candidate;
    } else if (fs.existsSync(candidate) && fs.statSync(candidate).isDirectory()) {
      file = path.join(candidate, 'index.html');
    }

    const found = Boolean(file) && fs.existsSync(file);
    const servedFile = found ? file : path.join(buildDir, '404.html');
    const status = found ? 200 : 404;
    served.push({ url: req.url, status, file: path.relative(buildDir, servedFile) });
    res.writeHead(status, {
      'content-type': MIME[path.extname(servedFile)] ?? 'application/octet-stream',
      'cache-control': 'no-store',
    });
    fs.createReadStream(servedFile).pipe(res);
  });
  return new Promise((resolve) => server.listen(port, '127.0.0.1', () => resolve(server)));
}

// ------------------------------------------------------------------ CDP client
async function connect(wsUrlIn) {
  const ws = new WebSocket(wsUrlIn);
  await new Promise((resolve, reject) => {
    ws.onopen = resolve;
    ws.onerror = (e) => reject(new Error(`ws error: ${e.message ?? e}`));
  });
  let nextId = 1;
  const pending = new Map();
  const events = [];
  ws.onmessage = (m) => {
    const msg = JSON.parse(m.data);
    if (msg.id && pending.has(msg.id)) {
      const { resolve, reject } = pending.get(msg.id);
      pending.delete(msg.id);
      msg.error ? reject(new Error(JSON.stringify(msg.error))) : resolve(msg.result);
    } else if (msg.method) {
      events.push(msg);
    }
  };
  const send = (method, params = {}) =>
    new Promise((resolve, reject) => {
      const id = nextId++;
      pending.set(id, { resolve, reject });
      ws.send(JSON.stringify({ id, method, params }));
    });
  return { ws, send, events };
}

const READ_JS = `(() => {
  const host = document.querySelector('flt-semantics-host');
  const text = host ? (host.textContent || '').replace(/\\s+/g, ' ').trim() : '';
  return JSON.stringify({
    title: document.title,
    // Path, search and hash: the address bar is the criterion, so all of it.
    href: location.pathname + location.search + location.hash,
    booted: !!document.querySelector('flutter-view, flt-glass-pane, flt-scene-host'),
  });
})()`;

async function read(v) {
  const { result } = await v.send('Runtime.evaluate', {
    expression: READ_JS,
    returnByValue: true,
  });
  return JSON.parse(result.value);
}

async function settle(v, expectTitle = null, expectHref = null, timeoutMs = 40000) {
  const deadline = Date.now() + timeoutMs;
  let last = null;
  while (Date.now() < deadline) {
    try {
      last = await read(v);
      if (
        last.booted &&
        (!expectTitle || last.title === expectTitle) &&
        (!expectHref || last.href === expectHref)
      ) {
        return last;
      }
    } catch {
      // Target still coming up.
    }
    await sleep(300);
  }
  return last ?? (await read(v));
}

async function evaluate(v, expression) {
  const { result, exceptionDetails } = await v.send('Runtime.evaluate', {
    expression,
    returnByValue: true,
    awaitPromise: true,
  });
  if (exceptionDetails) throw new Error(JSON.stringify(exceptionDetails));
  return result.value;
}

// Every page opened this run, kept after it is closed: the console transcript is
// read at the end, and a page closed early is exactly where a quiet error would
// be missed.
const opened = [];

async function open(url) {
  const target = await (
    await fetch(`http://127.0.0.1:9333/json/new?${encodeURIComponent(url)}`, {
      method: 'PUT',
    })
  ).json();
  const client = await connect(target.webSocketDebuggerUrl);
  await client.send('Runtime.enable');
  await client.send('Log.enable');
  await client.send('Page.enable');
  const visit = { url, targetId: target.id, ...client };
  opened.push(visit);
  return visit;
}

async function close(v) {
  if (v.closed) return;
  v.closed = true;
  v.ws.close();
  await fetch(`http://127.0.0.1:9333/json/close/${v.targetId}`).catch(() => {});
}

async function enableSemantics(v, timeoutMs = 40000) {
  const deadline = Date.now() + timeoutMs;
  let clickedAt = 0;
  while (Date.now() < deadline) {
    const state = await read(v);
    const { result } = await v.send('Runtime.evaluate', {
      expression: `(() => (document.querySelector('flt-semantics-host')?.textContent || '').length)()`,
      returnByValue: true,
    });
    if (result.value > 0) return true;
    if (state.booted && Date.now() - clickedAt > 4000) {
      clickedAt = Date.now();
      await sleep(2500);
      await evaluate(
        v,
        `(() => {
          const p = document.querySelector('flt-semantics-placeholder');
          if (p) p.click();
        })()`,
      );
    }
    await sleep(300);
  }
  return false;
}

const results = [];
const record = (name, ok, detail) => {
  results.push({ name, ok, detail });
  console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}\n      ${detail}`);
};

// ---------------------------------------------------------------------- main
const fallback = path.join(buildDir, '404.html');
if (!fs.existsSync(fallback)) {
  console.error(
    `no 404.html in ${buildDir}\n` +
      'A static host has nothing to serve for an unknown path without it. ' +
      'Build first: `flutter build web --release`.',
  );
  process.exit(2);
}

const server = await serve();
const userDataDir = fs.mkdtempSync('/tmp/synapse-static-chrome-');
const chrome = spawn(
  CHROME,
  [
    '--headless=new',
    '--remote-debugging-port=9333',
    `--user-data-dir=${userDataDir}`,
    '--no-first-run',
    '--no-default-browser-check',
    '--hide-scrollbars',
    '--window-size=900,700',
    'about:blank',
  ],
  { stdio: ['ignore', 'ignore', 'pipe'] },
);
let chromeErr = '';
chrome.stderr.on('data', (d) => (chromeErr += d.toString()));

let version = null;
for (let i = 0; i < 60 && !version; i++) {
  try {
    version = await (await fetch('http://127.0.0.1:9333/json/version')).json();
  } catch {
    await sleep(250);
  }
}
if (!version) {
  console.error('chrome did not start:\n' + chromeErr);
  server.close();
  process.exit(2);
}
console.log(
  `chrome: ${version.Browser}\n` +
    `static host: ${buildDir} at http://127.0.0.1:${port} (no rewrite; 404.html + 404)\n`,
);

try {
  // The premise. If the server answered an unknown path with index.html this
  // would be the 0010 harness again, and every check below would be vacuous.
  const probe = await fetch(`http://127.0.0.1:${port}/notes`);
  const probeBody = await probe.text();
  const sourceFallback = fs.readFileSync(fallback, 'utf8');
  record(
    'the server under test answers an unknown path with 404.html and HTTP 404',
    probe.status === 404 && probeBody === sourceFallback,
    `status=${probe.status} body is build/web/404.html=${probeBody === sourceFallback} bytes=${probeBody.length}`,
  );

  // The published copy is the one under `web/`. `flutter build web` copies the
  // directory wholesale, so this is what pins the artifact that would be
  // deployed to the file this repository reviews — a hand-edited `build/` would
  // otherwise pass every check below while shipping something else.
  const sourceFile = path.resolve(`${here}/../web/404.html`);
  const published = fs.existsSync(sourceFile) && fs.readFileSync(sourceFile, 'utf8') === sourceFallback;
  record(
    'the fallback in the build output is the one committed under web/',
    published,
    published
      ? `build/web/404.html is byte-identical to web/404.html (${sourceFallback.length} bytes)`
      : `web/404.html ${fs.existsSync(sourceFile) ? 'differs from' : 'is missing beside'} build/web/404.html`,
  );

  // A deep link, and the citation-span query the third criterion is about. The
  // href compared is the whole address bar — path *and* query — because "the
  // link still reads as the screen it opens" is what is being checked.
  for (const [route, title, marker] of [
    ['/ask', 'Ask · Synapse', 'Ask your notebook'],
    ['/notes/anything-at-all?start=10&end=20', 'Note · Synapse', null],
    ['/settings', 'Settings · Synapse', 'Save key'],
  ]) {
    const v = await open(`http://127.0.0.1:${port}${route}`);
    const state = await settle(v, title, route);
    record(
      `${route} opens through the fallback with its location intact`,
      state.title === title && state.href === route && state.booted,
      `title=${JSON.stringify(state.title)} href=${JSON.stringify(state.href)} booted=${state.booted}`,
    );
    if (marker) {
      await settle(v);
      const on = await enableSemantics(v);
      const after = await read(v);
      // The whole semantics tree, not a prefix: a screen's own marker can sit
      // below a paragraph of introduction, and a truncated read would fail for
      // the length of the text rather than the state of the screen.
      const rendered = await evaluate(
        v,
        `(() => (document.querySelector('flt-semantics-host')?.textContent || '').replace(/\\s+/g,' ').trim())()`,
      );
      record(
        `the screen behind ${route} rendered, not just its title`,
        on && String(rendered).includes(marker),
        on
          ? `rendered=${JSON.stringify(String(rendered).slice(0, 200))}`
          : 'the semantics tree did not activate, so the rendered text is UNVERIFIED',
      );
    }
    await close(v);
  }

  // The mechanism, stated as the smallest case: the request for the deep link
  // was answered with 404.html and a 404, and the document that then booted is
  // index.html — the app got to the screen through the fallback, not around it.
  const sawFallbackForDeepPath = served.some(
    (s) => s.url.startsWith('/ask') && s.status === 404 && s.file === '404.html',
  );
  const sawEntryPoint = served.some(
    (s) => s.status === 200 && s.file === 'index.html',
  );
  record(
    'the deep link was served the fallback, and the app was served the entry point',
    sawFallbackForDeepPath && sawEntryPoint,
    `404.html served for /ask=${sawFallbackForDeepPath}, index.html served=${sawEntryPoint}`,
  );

  // A second load of a deep link, with its own target: the fallback is not a
  // one-shot and nothing it leaves behind is what makes the next one work.
  const again = await open(
    `http://127.0.0.1:${port}/notes/anything-at-all?start=10&end=20`,
  );
  const againState = await settle(
    again,
    'Note · Synapse',
    '/notes/anything-at-all?start=10&end=20',
  );
  record(
    'the fallback works on a fresh load, and a citation span rides along',
    againState.href === '/notes/anything-at-all?start=10&end=20' && againState.booted,
    `href=${JSON.stringify(againState.href)} title=${JSON.stringify(againState.title)}`,
  );

  // Nothing threw on the way through. The restorer runs before the framework and
  // touches history, which is exactly where a quiet error would hide.
  const problems = [];
  for (const v of opened) {
    for (const e of v.events) {
      if (e.method === 'Runtime.exceptionThrown') {
        problems.push(`${v.url} exception: ${e.params?.exceptionDetails?.text}`);
      } else if (e.method === 'Log.entryAdded') {
        const level = e.params?.entry?.level;
        const text = e.params?.entry?.text ?? '';
        if (level === 'error' && !/favicon/i.test(text)) {
          problems.push(`${v.url} console error: ${text}`);
        }
      }
    }
  }
  record(
    'the fallback and the restore raise no exception and log no error',
    problems.length === 0,
    problems.length ? problems.join('\n      ') : `0 problems over ${opened.length} page loads`,
  );
} finally {
  for (const v of opened) await close(v);
  chrome.kill('SIGKILL');
  server.close();
  fs.rmSync(userDataDir, { recursive: true, force: true });
}

const failed = results.filter((r) => !r.ok);
console.log(`\n${results.length - failed.length}/${results.length} static-host checks passed`);
process.exit(failed.length ? 1 : 0);
