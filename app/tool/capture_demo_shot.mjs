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
// It then deep-links to `demo-coffee` — the sample notebook's first note, which
// is seeded from a const list with fixed ids — and writes the **editor with the
// keyboard hidden** to `docs/demo-editor.png`. That state is the one a browser
// can honestly show: the web target has no on-screen keyboard at all, so a
// browser capture of the keyboard-visible state would be a capture of nothing
// real. The README's unverified list says where that state is evidenced
// instead, and why this image is not it.
//
// The editor capture is checked for being the editor rather than a re-run of
// the list. Flutter draws into a canvas, so the only DOM evidence is the
// semantics tree: the tool enables it, then requires the editor's own control
// to be announced (`Close note`) and the editing toolbar's keys **not** to be —
// the positive control is what makes the absence mean something.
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
// image itself. `--check` therefore compares **each capture against its own
// committed image** and exits non-zero when either differs, which turns "this
// screenshot is stale" into something a command says rather than something a
// reader finds.
//
// The regression gate runs `--check` straight after its browser step, and points
// both output paths at the branch under test: the gate invokes *this checkout's*
// copy of the harness while the branch supplies the build, so the defaults would
// compare main's images against main's build and pass on every branch forever.
// The gate never runs this file without `--check`; a gate whose check can rewrite
// the artifact it judges is a gate that passes forever.
//
// The risk that accepts is worth naming, because it is the reason this file once
// said it was deliberately not gated: a browser's PNG encoder is not promised to
// be byte-stable across versions, so a Chrome update can fail the gate on a tree
// whose app did not change. That failure is loud — it names the image and both
// byte counts — and the fix is to re-run the capture and commit it. Ticket 0072
// took that trade: a committed screenshot that no longer shows the app is worse
// than a missing one, and the byte-stability risk is a false failure rather than
// a false pass.
//
// It needs Node 22+ (built-in `fetch` and `WebSocket`), a `flutter build web` in
// [buildDir], and Google Chrome at the usual macOS path or wherever `CHROME_PATH`
// points. It serves the build itself because the app is a single-page route set
// and a file server would 404 its deep links.
//
// It serves on its own port (8902) rather than the harnesses'. The browser's
// DevTools port is not fixed at all: it takes one the browser chooses itself,
// because a fixed one survives the run that chose it — see `debugPort`.
//
// It also takes the **same machine-wide lock** `tool/verify_web.sh` takes, and
// for the same reason: a second browser run on this machine can attach to the
// first's debug port and then report on a page it did not load. Run it alone.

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

/// The editor capture sits beside the list capture, so an override of the first
/// path carries the second with it and the two cannot be aimed at two different
/// directories by a caller who meant to move both.
const editorOutPath = path.join(path.dirname(outPath), 'demo-editor.png');

/// The note the editor is captured on. A sample notebook id from
/// `lib/data/sample_notes.dart`, which is a const list with fixed ids, so the
/// deep link names a note that exists in a fresh profile's seeded database.
const EDITOR_ROUTE = '/notes/demo-coffee';
const CHROME =
  process.env.CHROME_PATH ??
  '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
/// The browser's DevTools port, taken from the browser this run starts rather
/// than fixed in advance.
///
/// A fixed debug port is not merely a collision risk: a headless Chrome left
/// behind by an earlier run keeps listening on it, and a harness that assumes the
/// port then attaches to *that* browser and reports on a page it never loaded —
/// which is worse than failing, because it looks like a measurement. Ticket 0048
/// found exactly that in the lens harness, where a stale browser had held a fixed
/// port for over a day. This harness is in the regression gate now, so the same
/// trap would put a comparison against some other build's screen on every merge:
/// a false failure at best and a false pass at worst, on the step whose whole job
/// is to stop false passes. `--remote-debugging-port=0` makes Chrome choose, and
/// the connection is to the URL it prints on its own stderr.
let debugPort = null;

/// The lock `tool/verify_web.sh` also takes. Same directory, same name: the
/// collision it prevents is between processes, not between scripts.
const LOCK = path.join(process.env.TMPDIR ?? '/tmp', 'synapse-verify-web.lock');

/// The window the README renders, and one device pixel per CSS pixel so the file
/// is what it says it is.
const WIDTH = 500;
const HEIGHT = 757;

/// The name the app goes by. The screenshot said "Recall" for two weeks after the
/// rename, and this is the assertion that would have said so.
const APP_NAME = 'Synapse';

/// A 500×757 page of flat colour compresses to a few kilobytes; anything with
/// content on it does not. The current captures are around 70KB and around 30KB,
/// so this is a floor well below both that still catches a blank page.
const MIN_PLAUSIBLE_BYTES = 10_000;

/// The names the editing toolbar is announced as — the bar's own container
/// label and its nine keys, at
/// `lib/presentation/editor/note_editing_toolbar.dart` (ticket 0081 put every
/// action on one bar and removed the `More` key).
///
/// The bar's container label is the load-bearing one: it is an explicit
/// `Semantics(label:)`, which the engine writes to `aria-label`, whereas a key's
/// name comes from a `Tooltip` and whether that reaches the DOM at all is the
/// engine's business. So the check is that the **bar's** name is absent, and the
/// key names are reported alongside it as detail.
const TOOLBAR_LABELS = [
  'Editing toolbar',
  'Bold',
  'Italic',
  'Code',
  'Heading',
  'Bulleted list',
  'Numbered list',
  'Checklist',
  'Image',
  'Tags',
];

/// The editor's own body control, announced. An explicit `Semantics(label:)` on
/// the screen (`note_editor_screen.dart:2002`), so it is the reliable positive
/// control: the same query found this name, therefore a missing name means the
/// control is absent rather than that the query reads nothing.
const EDITOR_LABEL = 'Note body';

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
      `http://127.0.0.1:${debugPort}/json/new?${encodeURIComponent(url)}`,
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
  // settle rather than a race won — the same choice the other browser
  // harnesses make.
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

/// Every name the app's semantics tree announces, read from the DOM.
///
/// The app draws into a canvas, so this is the only text a harness can read back
/// out of it. Flutter web keeps semantics **off** until a reader asks for it, so
/// the first thing this does is click the placeholder the engine puts up for
/// exactly that purpose. The names are read from `aria-label` and from `title`,
/// because which attribute a Material control's tooltip becomes is the engine's
/// business and this check is about the control being there.
///
/// The walk descends through **shadow roots**: the engine's scene and semantics
/// hosts live inside `flt-glass-pane`'s shadow root in the renderer this build
/// uses, and `document.querySelectorAll` does not pierce one. Measured, not
/// assumed — the first version of this function read zero names while the app
/// was on screen, which is exactly the failure mode a check like this must not
/// report as "the control is absent".
///
/// Returns `null` when the placeholder is missing, so a caller reports "I could
/// not read the tree" rather than "the control is absent" — the two are
/// different facts and only one of them is about the app.
async function semanticsNames(v) {
  const found = await v
    .send('Runtime.evaluate', {
      expression: `(async () => {
        const placeholder = document.querySelector('flt-semantics-placeholder')
          ?? (document.querySelector('flutter-view')?.shadowRoot ?? document)
               .querySelector('flt-semantics-placeholder');
        if (!placeholder) return null;
        placeholder.click();
        await new Promise((r) => setTimeout(r, 900));

        const names = [];
        let semanticsNodes = 0;
        let shadowRoots = 0;
        const walk = (root) => {
          for (const node of root.querySelectorAll('*')) {
            if (node.tagName.toLowerCase() === 'flt-semantics') semanticsNodes++;
            const label = node.getAttribute('aria-label');
            const title = node.getAttribute('title');
            if (label) names.push(label);
            if (title) names.push(title);
            if (node.shadowRoot) {
              shadowRoots++;
              walk(node.shadowRoot);
            }
          }
        };
        walk(document);
        return { names, semanticsNodes, shadowRoots };
      })()`,
      returnByValue: true,
      awaitPromise: true,
    })
    .then((r) => r.result.value ?? null)
    .catch(() => null);
  if (found === null || typeof found !== 'object') return null;
  semanticsNames.lastRead = found;
  return Array.isArray(found.names) ? found.names : null;
}

/// What the last [semanticsNames] call saw, for the run's own diagnostics.
semanticsNames.lastRead = null;

// ---------------------------------------------------------------------- main
// The machine-wide lock, taken before anything binds a port — the collision it
// prevents *is* the port collision — and released in the `finally` below.
const releaseLock = () => {
  try {
    fs.rmdirSync(LOCK);
  } catch {
    // Not held by this process; nothing to release.
  }
};

// The `finally` below covers a failed check and a thrown error, but not the
// `process.exit(2)` on "chrome did not start", which terminates without running
// it. A lock left by that path is worse than the failure that made it: the next
// run — and now, on every merge, the regression gate's browser step — waits five
// minutes for a lock nobody holds and then fails for that reason instead. The
// exit handler runs on `process.exit()` too, and `rmdirSync` is synchronous, so
// it is allowed there.
process.on('exit', releaseLock);

let holdsLock = false;
for (let i = 0; i < 150 && !holdsLock; i++) {
  try {
    fs.mkdirSync(LOCK);
    holdsLock = true;
  } catch {
    await sleep(2000);
  }
}
if (!holdsLock) {
  console.error(
    `error: another browser verification has held ${LOCK} for 5 minutes\n` +
      '       if nothing is running, remove it',
  );
  process.exit(1);
}

let server;
try {
  server = await serve();
} catch (error) {
  releaseLock();
  throw error;
}
const userDataDir = fs.mkdtempSync('/tmp/synapse-demo-chrome-');
const chrome = spawn(
  CHROME,
  [
    '--headless=new',
    '--remote-debugging-port=0',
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

/// The checks every image passes before it is written or compared: a real PNG at
/// the size the README renders, with content on it rather than flat colour.
///
/// These are the two self-checks the harness had for its single capture, applied
/// to each capture rather than to the first one only — a second image that was a
/// blank canvas would otherwise be committed without a word.
const checkCapture = (what, shot) => {
  const size = pngSize(shot);
  record(
    size !== null && size.width === WIDTH && size.height === HEIGHT,
    `${what}: the capture is ${WIDTH}×${HEIGHT}`,
    size ? `the PNG declares ${size.width}×${size.height}` : 'not a PNG',
  );
  record(
    shot.length >= MIN_PLAUSIBLE_BYTES,
    `${what}: the capture has content rather than a blank page`,
    `${shot.length} bytes against a floor of ${MIN_PLAUSIBLE_BYTES}`,
  );
};

/// Every screen this run photographs, in the order it visits them.
const captures = [];

let page = null;
try {
  let version = null;
  for (let i = 0; i < 60 && !version; i++) {
    // Chrome prints the port it chose on its own stderr, because
    // `--remote-debugging-port=0` means it chose.
    const found = chromeErr.match(/ws:\/\/127\.0\.0\.1:(\d+)\//);
    if (found) debugPort = Number(found[1]);
    try {
      version = await (
        await fetch(`http://127.0.0.1:${debugPort}/json/version`)
      ).json();
    } catch {
      version = null;
      await sleep(250);
    }
  }
  if (!version) {
    console.error('chrome did not start:\n' + chromeErr);
    process.exit(2);
  }
  console.log(`chrome: ${version.Browser} on debug port ${debugPort}`);
  console.log(`serving: ${buildDir} at ${siteUrl('/notes')}`);

  // ------------------------------------------------------- 1. the notes list
  page = await open(siteUrl('/notes'));
  const booted = await settle(page);
  record(
    booted,
    'the app boots in the browser',
    `looked for flutter-view at ${siteUrl('/notes')}`,
  );

  const shown = await title(page);
  record(
    shown.includes(APP_NAME),
    `the page names the app ${APP_NAME}`,
    `document.title was ${JSON.stringify(shown)} — the screenshot this replaces was ` +
      'taken before the rename and still said Recall',
  );

  const listShot = await shoot(page);
  checkCapture('the notes list', listShot);
  captures.push({ what: 'the notes list', out: outPath, shot: listShot });

  // ----------------------------------------- 2. the editor, keyboard hidden
  // A full navigation rather than a click on a card, because the app draws a
  // canvas: the login-free way to a known note is the route's own address, and
  // the sample notebook's ids are const (`lib/data/sample_notes.dart`). It is
  // navigated to *after* the seeding settle above, so the note exists by the
  // time the router looks it up.
  await page.send('Page.navigate', { url: siteUrl(EDITOR_ROUTE) });
  const editorBooted = await settle(page);
  record(
    editorBooted,
    'the editor boots in the browser',
    `looked for flutter-view at ${siteUrl(EDITOR_ROUTE)}`,
  );

  const editorTitle = await title(page);
  record(
    editorTitle.includes(APP_NAME),
    `the editor page names the app ${APP_NAME}`,
    `document.title was ${JSON.stringify(editorTitle)} on a deep link`,
  );

  const editorShot = await shoot(page);
  checkCapture('the editor', editorShot);
  captures.push({
    what: 'the editor with the keyboard hidden',
    out: editorOutPath,
    shot: editorShot,
  });

  record(
    !editorShot.equals(listShot),
    'the editor capture is not the list capture',
    editorShot.equals(listShot)
      ? 'the two are byte-identical, so the deep link did not leave the list'
      : `two different screens: ${listShot.length} and ${editorShot.length} bytes`,
  );

  // The only text a canvas app exposes: its semantics tree, which the engine
  // keeps off until asked. See `semanticsNames`.
  const names = await semanticsNames(page);
  const announced = names ?? [];
  const read = semanticsNames.lastRead;
  record(
    names !== null,
    'the app exposes a semantics tree to read',
    names === null
      ? 'no flt-semantics-placeholder on the page, so no name could be read'
      : `${announced.length} names announced from ${read.semanticsNodes} semantics ` +
        `nodes across ${read.shadowRoots} shadow root(s)`,
  );
  const controlFound = announced.includes(EDITOR_LABEL);
  console.log(
    `      names the app announced: ${
      announced.length === 0
        ? '(none)'
        : announced.map((n) => JSON.stringify(n)).join(', ')
    }`,
  );
  record(
    controlFound,
    `the editor is on screen: ${JSON.stringify(EDITOR_LABEL)} is announced`,
    controlFound
      ? `found ${JSON.stringify(EDITOR_LABEL)}`
      : `looked for ${JSON.stringify(EDITOR_LABEL)} among ${announced.length} names`,
  );
  const barLabels = TOOLBAR_LABELS.filter((label) => announced.includes(label));
  // The positive control is part of this check rather than a neighbour of it: a
  // tree that announced nothing would make the bar's absence prove nothing, and
  // a check that passes on an unreadable tree is the failure this harness exists
  // to avoid.
  record(
    barLabels.length === 0 && controlFound,
    'the keyboard is hidden: no editing toolbar is on screen',
    barLabels.length > 0
      ? `found ${barLabels.map((k) => JSON.stringify(k)).join(', ')}, which the web target has no keyboard to raise`
      : controlFound
        ? `none of ${TOOLBAR_LABELS.length} toolbar names is announced, and ` +
          `${JSON.stringify(EDITOR_LABEL)} was, so the query reads names rather than nothing`
        : `none of ${TOOLBAR_LABELS.length} toolbar names is announced, but neither was ` +
          `${JSON.stringify(EDITOR_LABEL)} — nothing was read, so this is not evidence`,
  );

  // ------------------------------------------------- write, or compare both
  for (const { what, out, shot } of captures) {
    const committed = fs.existsSync(out) ? fs.readFileSync(out) : null;
    const same = committed !== null && committed.equals(shot);

    if (checkOnly) {
      record(
        same,
        `${what}: the committed screenshot matches the app`,
        committed === null
          ? `${out} does not exist`
          : same
            ? `identical, byte for byte (${shot.length} bytes)`
            : `${out} is ${committed.length} bytes and a fresh capture is ` +
              `${shot.length} — run without --check to refresh it`,
      );
    } else {
      fs.mkdirSync(path.dirname(out), { recursive: true });
      fs.writeFileSync(out, shot);
      console.log(
        `\nwrote ${out}\n      ${shot.length} bytes, ${WIDTH}×${HEIGHT}` +
          (committed === null
            ? ' (new file)'
            : same
              ? ' — unchanged, so the app still looks like the README says'
              : ` — CHANGED, previously ${committed.length} bytes`),
      );
    }
  }
} finally {
  if (page) {
    page.ws.close();
    await fetch(
      `http://127.0.0.1:${debugPort}/json/close/${page.targetId}`,
    ).catch(() => {});
  }
  chrome.kill('SIGKILL');
  server.close();
  fs.rmSync(userDataDir, { recursive: true, force: true });
  releaseLock();
}

console.log(
  `\n${checkOnly ? 'check' : 'capture'}: ${failures ? `${failures} failed` : 'all checks passed'}`,
);
process.exit(failures ? 1 : 0);
