#!/usr/bin/env node
// The root README's demo screenshot, produced by a command rather than by hand.
//
//   node tool/capture_demo_shot.mjs [buildDir] [port] [outPath]
//   node tool/capture_demo_shot.mjs --check
//
// ## Why this exists
//
// `docs/demo-notebook.png` is the only image in the product README that shows the
// app as a whole, and it went stale four ways at once without anyone noticing: it
// showed the app under its **previous name**, with the old tagline, "New note" as
// a full-width list button where the bottom bar's plus now lives, and the old
// Material navigation bar, type and icons. The README's own rule is that every
// claim is one a command produced. A screenshot is a claim, so it gets a command.
//
// ## What it does
//
// It serves the **built** web app on a local port, drives it in headless Chrome
// over the DevTools Protocol at the size the README renders (500×757, one device
// pixel per CSS pixel), waits for the app to boot and for its sample notebook to
// seed, and writes the window to `docs/demo-notebook.png`.
//
// The Chrome profile is a fresh temporary directory on every run. That is what
// makes the capture the *first run* the README describes: the sample notebook and
// the banner explaining it appear once, when the database is empty, and a reused
// profile would photograph a returning user's app instead.
//
// Two things are asserted before the image is written, because a screenshot tool
// that cannot tell a blank canvas from a booted app is a screenshot tool that
// lies quietly:
//
//   * `document.title` names the app — the check that would have caught the
//     screenshot still saying "Recall" long after the rename;
//   * the capture is a plausible page rather than a flat one, judged by size and
//     by the PNG's own declared dimensions.
//
// The app draws into a canvas, so there is no text to assert against inside the
// image itself. `--check` therefore compares the **capture against the committed
// image** and exits non-zero when they differ, which turns "this screenshot is
// stale" into something a command says rather than something a reader finds. It
// is deliberately not wired into a gate: a browser's PNG encoder is not promised
// to be byte-stable across versions, and a gate that fails for that reason
// teaches people to ignore gates.
//
// It needs Node 22+ (built-in `fetch` and `WebSocket`), a `flutter build web` in
// [buildDir], and Google Chrome at the usual macOS path or wherever `CHROME_PATH`
// points. It serves the build itself because the app is a single-page route set
// and a file server would 404 its deep links.
//
// It uses its own ports (8902 and debug 9335) rather than the harnesses' — those
// are fixed, and the fix for two of them sharing one is separate ports.

import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawn } from 'node:child_process';

const here = path.dirname(fileURLToPath(import.meta.url));
const checkOnly = process.argv.includes('--check');
const positional = process.argv.slice(2).filter((a) => !a.startsWith('--'));
const buildDir = path.resolve(positional[0] ?? `${here}/../build/web`);
const port = Number(positional[1] ?? 8902);
const outPath = path.resolve(positional[2] ?? `${here}/../../docs/demo-notebook.png`);
const CHROME =
  process.env.CHROME_PATH ??
  '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const DEBUG_PORT = 9335;

/// The window the README renders, and one device pixel per CSS pixel so the file
/// is what it says it is.
const WIDTH = 500;
const HEIGHT = 757;

/// The name the app goes by. The screenshot said "Recall" for two weeks after the
/// rename, and this is the assertion that would have said so.
const APP_NAME = 'Synapse';

/// A 500×757 page of flat colour compresses to a few kilobytes; anything with
/// content on it does not. The current capture is around 70KB, so this is a floor
/// well below it that still catches a blank page.
const MIN_PLAUSIBLE_BYTES = 10_000;

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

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

/** The base href the build was made with — what `--base-href` wrote into it. */
function baseHrefOf(dir) {
  const html = fs.readFileSync(path.join(dir, 'index.html'), 'utf8');
  const found = html.match(/<base\s+href="([^"]*)"/);
  if (!found) throw new Error(`no <base href> in ${dir}/index.html`);
  return found[1];
}

const mount = (() => {
  let m = baseHrefOf(buildDir);
  if (!m.startsWith('/')) m = `/${m}`;
  if (!m.endsWith('/')) m = `${m}/`;
  return m;
})();
const mountPrefix = mount === '/' ? '' : mount.slice(0, -1);
const siteUrl = (route) => `http://127.0.0.1:${port}${mountPrefix}${route}`;

/** Serves the build, with the single-page fallback a deep link needs. */
function serve() {
  const server = http.createServer((req, res) => {
    const urlPath = decodeURIComponent(req.url.split('?')[0]);
    const inMount =
      mount === '/' || urlPath === mountPrefix || urlPath.startsWith(mount);
    if (!inMount) {
      res.writeHead(404, { 'content-type': 'text/plain' });
      res.end('not this host\n');
      return;
    }
    const relative = urlPath.slice(mountPrefix.length) || '/';
    let file = path.resolve(buildDir, `.${relative}`);
    const inside =
      file === buildDir || file.startsWith(`${buildDir}${path.sep}`);
    if (!inside || !fs.existsSync(file) || fs.statSync(file).isDirectory()) {
      file = path.join(buildDir, 'index.html');
    }
    res.writeHead(200, {
      'content-type': MIME[path.extname(file)] ?? 'application/octet-stream',
      'cache-control': 'no-store',
    });
    fs.createReadStream(file).pipe(res);
  });
  return new Promise((resolve) =>
    server.listen(port, '127.0.0.1', () => resolve(server)),
  );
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
  ws.onmessage = (m) => {
    const msg = JSON.parse(m.data);
    if (!msg.id || !pending.has(msg.id)) return;
    const { resolve, reject } = pending.get(msg.id);
    pending.delete(msg.id);
    msg.error
      ? reject(new Error(JSON.stringify(msg.error)))
      : resolve(msg.result);
  };
  const send = (method, params = {}) =>
    new Promise((resolve, reject) => {
      const id = nextId++;
      pending.set(id, { resolve, reject });
      ws.send(JSON.stringify({ id, method, params }));
    });
  return { ws, send };
}

/** Opens a fresh page at [url] and returns a connected client for it. */
async function open(url) {
  const target = await (
    await fetch(
      `http://127.0.0.1:${DEBUG_PORT}/json/new?${encodeURIComponent(url)}`,
      { method: 'PUT' },
    )
  ).json();
  const client = await connect(target.webSocketDebuggerUrl);
  await client.send('Runtime.enable');
  await client.send('Page.enable');
  await client.send('Emulation.setDeviceMetricsOverride', {
    width: WIDTH,
    height: HEIGHT,
    deviceScaleFactor: 1,
    mobile: false,
  });
  return { url, targetId: target.id, ...client };
}

/** Waits for the app's view to exist and its first frames to have landed. */
async function settle(v, timeoutMs = 45000) {
  const deadline = Date.now() + timeoutMs;
  let booted = false;
  while (Date.now() < deadline) {
    booted = await v
      .send('Runtime.evaluate', {
        expression:
          "!!document.querySelector('flutter-view, flt-glass-pane, flt-scene-host')",
        returnByValue: true,
      })
      .then((r) => Boolean(r.result.value))
      .catch(() => false);
    if (booted) break;
    await sleep(300);
  }
  // The app seeds its seven sample notes and indexes them, and opens its
  // database, all asynchronously. There is no event to wait for, so this is a
  // settle rather than a race won — the same choice the nav-lens capture makes.
  await sleep(7000);
  return booted;
}

/** The page's own title, which is DOM even though the app draws into a canvas. */
async function title(v) {
  return v
    .send('Runtime.evaluate', {
      expression: 'document.title',
      returnByValue: true,
    })
    .then((r) => String(r.result.value ?? ''))
    .catch(() => '');
}

/** A full-window PNG. */
async function shoot(v) {
  const shot = await v.send('Page.captureScreenshot', {
    format: 'png',
    captureBeyondViewport: false,
  });
  return Buffer.from(shot.data, 'base64');
}

/** The width and height a PNG declares, read from its IHDR — no decoder needed. */
function pngSize(buffer) {
  if (buffer.readUInt32BE(0) !== 0x89504e47) return null;
  return { width: buffer.readUInt32BE(16), height: buffer.readUInt32BE(20) };
}

// ---------------------------------------------------------------------- main
const server = await serve();
const userDataDir = fs.mkdtempSync('/tmp/synapse-demo-chrome-');
const chrome = spawn(
  CHROME,
  [
    '--headless=new',
    `--remote-debugging-port=${DEBUG_PORT}`,
    `--user-data-dir=${userDataDir}`,
    '--no-first-run',
    '--no-default-browser-check',
    '--hide-scrollbars',
    '--force-device-scale-factor=1',
    `--window-size=${WIDTH},${HEIGHT}`,
    'about:blank',
  ],
  { stdio: ['ignore', 'ignore', 'pipe'] },
);
let chromeErr = '';
chrome.stderr.on('data', (d) => (chromeErr += d.toString()));

let failures = 0;
const record = (ok, name, detail) => {
  if (!ok) failures++;
  console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}\n      ${detail}`);
};

let page = null;
try {
  let version = null;
  for (let i = 0; i < 60 && !version; i++) {
    try {
      version = await (
        await fetch(`http://127.0.0.1:${DEBUG_PORT}/json/version`)
      ).json();
    } catch {
      await sleep(250);
    }
  }
  if (!version) {
    console.error('chrome did not start:\n' + chromeErr);
    process.exit(2);
  }
  console.log(`chrome: ${version.Browser}`);
  console.log(`serving: ${buildDir} at ${siteUrl('/notes')}`);

  page = await open(siteUrl('/notes'));
  const booted = await settle(page);
  record(booted, 'the app boots in the browser', `looked for flutter-view at ${siteUrl('/notes')}`);

  const shown = await title(page);
  record(
    shown.includes(APP_NAME),
    `the page names the app ${APP_NAME}`,
    `document.title was ${JSON.stringify(shown)} — the screenshot this replaces was ` +
      'taken before the rename and still said Recall',
  );

  const shot = await shoot(page);
  const size = pngSize(shot);
  record(
    size !== null && size.width === WIDTH && size.height === HEIGHT,
    `the capture is ${WIDTH}×${HEIGHT}`,
    size ? `the PNG declares ${size.width}×${size.height}` : 'not a PNG',
  );
  record(
    shot.length >= MIN_PLAUSIBLE_BYTES,
    'the capture has content rather than a blank page',
    `${shot.length} bytes against a floor of ${MIN_PLAUSIBLE_BYTES}`,
  );

  const committed = fs.existsSync(outPath) ? fs.readFileSync(outPath) : null;
  const same = committed !== null && committed.equals(shot);

  if (checkOnly) {
    record(
      same,
      'the committed screenshot matches the app',
      committed === null
        ? `${outPath} does not exist`
        : same
          ? `identical, byte for byte (${shot.length} bytes)`
          : `the committed image is ${committed.length} bytes and a fresh capture is ` +
            `${shot.length} — run without --check to refresh it`,
    );
  } else {
    fs.mkdirSync(path.dirname(outPath), { recursive: true });
    fs.writeFileSync(outPath, shot);
    console.log(
      `\nwrote ${outPath}\n      ${shot.length} bytes, ${size.width}×${size.height}` +
        (committed === null
          ? ' (new file)'
          : same
            ? ' — unchanged, so the app still looks like the README says'
            : ` — CHANGED, previously ${committed.length} bytes`),
    );
  }
} finally {
  if (page) {
    page.ws.close();
    await fetch(
      `http://127.0.0.1:${DEBUG_PORT}/json/close/${page.targetId}`,
    ).catch(() => {});
  }
  chrome.kill('SIGKILL');
  server.close();
  fs.rmSync(userDataDir, { recursive: true, force: true });
}

console.log(
  `\n${checkOnly ? 'check' : 'capture'}: ${failures ? `${failures} failed` : 'all checks passed'}`,
);
process.exit(failures ? 1 : 0);
