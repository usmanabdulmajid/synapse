#!/usr/bin/env node
// Browser evidence for ticket 0010.
//
// The host suite cannot see a URL: `flutter test --platform chrome` will not
// compile, because the database layer reaches `dart:ffi`. So this drives the
// **built** web app in headless Chrome over the DevTools Protocol and reads
// back the tab title, the address bar, the rendered text and the console.
//
// It is a verification harness, not part of the test gate. It exists so the
// claim in the README is a command someone else can run.
//
// Usage: node tool/verify_web_url.mjs [buildDir] [port] [mount]
//
// Needs Node 22+ — it uses the built-in `fetch` and `WebSocket` — and Google
// Chrome, found at the usual macOS path or wherever `CHROME_PATH` points.
// It serves the build itself, with the single-page fallback a deep link needs,
// so a plain `python3 -m http.server` is not a substitute: that answers an
// unknown path with a 404 and every check below would fail for the wrong reason.
//
// The build is served at the mount it was made for. `deploy-web.yml` builds with
// `--base-href "/${repo}/"`, so the Pages app lives at `/synapse/` and its URL
// strategy strips that prefix before the router sees a location — serving such a
// build at the root would load its assets from a path that does not exist. The
// mount therefore defaults to the base href inside the build, and a root deploy
// is asked for explicitly with a root build and a `/` mount.

import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawn } from 'node:child_process';

const here = path.dirname(fileURLToPath(import.meta.url));
const buildDir = path.resolve(process.argv[2] ?? `${here}/../build/web`);
const port = Number(process.argv[3] ?? 8899);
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

/** A path with a leading and a trailing slash, whichever way it was written. */
function normalizeMount(value) {
  let mount = value;
  if (!mount.startsWith('/')) mount = `/${mount}`;
  if (!mount.endsWith('/')) mount = `${mount}/`;
  return mount;
}

/** The base href the build was made with — what `--base-href` wrote into it. */
function baseHrefOf(dir) {
  const html = fs.readFileSync(path.join(dir, 'index.html'), 'utf8');
  const found = html.match(/<base\s+href="([^"]*)"/);
  if (!found) throw new Error(`no <base href> in ${dir}/index.html`);
  return found[1];
}

const mount = normalizeMount(process.argv[4] ?? baseHrefOf(buildDir));
/** The mount without its trailing slash: `/synapse`, or the empty string. */
const mountPrefix = mount === '/' ? '' : mount.slice(0, -1);
/** The URL a route is requested at, through the mount. */
const siteUrl = (route) => `http://127.0.0.1:${port}${mountPrefix}${route}`;
/** What the address bar must hold for that route: the mount is part of the link. */
const shownPath = (route) => `${mountPrefix}${route}`;

/**
 * Serves the build at [mount], with the single-page fallback a deep link needs:
 * a path that is not a file is answered with the entry point. A request outside
 * the mount belongs to another site, which is what the root of a `/<repo>/`
 * deploy is — this harness is not that site, and says so with a 404.
 */
function serve() {
  const server = http.createServer((req, res) => {
    const urlPath = decodeURIComponent(req.url.split('?')[0]);
    const inMount =
      mount === '/' || urlPath === mountPrefix || urlPath.startsWith(mount);
    if (!inMount) {
      res.writeHead(404, {
        'content-type': 'text/plain',
        'cache-control': 'no-store',
      });
      res.end(`nothing is served at ${urlPath} on this host\n`);
      return;
    }
    const relative = urlPath.slice(mountPrefix.length) || '/';
    let file = path.resolve(buildDir, `.${relative}`);
    const inside =
      file === buildDir || file.startsWith(`${buildDir}${path.sep}`);
    if (!inside || !fs.existsSync(file) || fs.statSync(file).isDirectory()) {
      // The single-page fallback: a deep link is not a file on disk. GitHub
      // Pages has no such fallback without its 404 trick, which is why the
      // README names the server as part of the deploy.
      file = path.join(buildDir, 'index.html');
    }
    res.writeHead(200, {
      'content-type': MIME[path.extname(file)] ?? 'application/octet-stream',
      'cache-control': 'no-store',
    });
    fs.createReadStream(file).pipe(res);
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
  const placeholder = document.querySelector('flt-semantics-placeholder');
  // textContent, not innerText: innerText is layout-dependent, and a node
  // Flutter has not painted yet reads as empty even though the semantics tree
  // is fully built. The text being asserted is what the screen says, not where
  // it was painted.
  const text = host ? (host.textContent || '').replace(/\\s+/g, ' ').trim() : '';
  return JSON.stringify({
    title: document.title,
    // The path and the fragment together, because a hash-form route is the
    // failure this check exists to catch: the app would still render Ask, and
    // the address bar would not name it.
    path: location.pathname + location.hash,
    booted: !!document.querySelector('flutter-view, flt-glass-pane, flt-scene-host'),
    placeholder: !!placeholder,
    text: text.slice(0, 600),
  });
})()`;

async function read(v) {
  const { result } = await v.send('Runtime.evaluate', {
    expression: READ_JS,
    returnByValue: true,
  });
  return JSON.parse(result.value);
}

/** Waits for the app to boot and its title to reach [expectTitle]. */
async function settle(v, expectTitle = null, timeoutMs = 30000) {
  const deadline = Date.now() + timeoutMs;
  let last = null;
  while (Date.now() < deadline) {
    try {
      last = await read(v);
      if (last.booted && (!expectTitle || last.title === expectTitle)) return last;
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
  return { url, targetId: target.id, ...client };
}

async function close(v) {
  v.ws.close();
  await fetch(`http://127.0.0.1:9333/json/close/${v.targetId}`).catch(() => {});
}

/** Turns on Flutter's semantics tree, which is what puts screen text in the DOM. */
async function enableSemantics(v, timeoutMs = 40000) {
  const deadline = Date.now() + timeoutMs;
  let clickedAt = 0;
  while (Date.now() < deadline) {
    const state = await read(v);
    if (state.text.length > 0) return true;
    // The placeholder is in the DOM before the app can honour a click on it, and
    // a click that lands too early is accepted by the DOM and ignored by the
    // app. So: only click after the app has booted, wait a beat for its frame
    // loop to be running, and retry occasionally rather than once. A single
    // click at page load is the race this replaces.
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
const server = await serve();
const userDataDir = fs.mkdtempSync('/tmp/synapse-chrome-');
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
  process.exit(2);
}
console.log(
  `chrome: ${version.Browser}\nserving: ${buildDir}\nmounted at ${mount} on http://127.0.0.1:${port}\n`,
);

const visits = [];
try {
  // 1. Deep links open the screen they name, and the tab says which screen.
  for (const [path, title] of [
    ['/notes', 'Notes · Synapse'],
    ['/ask', 'Ask · Synapse'],
    ['/settings', 'Settings · Synapse'],
    // The Settings directory's pages are addresses of their own, so a cold load
    // has to open the page and title the tab for it — the same contract the
    // three tabs have.
    ['/settings/answer', 'Answer generation · Synapse'],
    ['/settings/indexing', 'Search & indexing · Synapse'],
    ['/settings/data', 'Notebook & data · Synapse'],
    ['/settings/privacy', 'Privacy & storage · Synapse'],
    ['/settings/advanced', 'Advanced / Demo · Synapse'],
  ]) {
    const v = await open(siteUrl(path));
    visits.push(v);
    const state = await settle(v, title);
    record(
      `cold load of ${path} opens it and titles the tab`,
      state.title === title && state.path === shownPath(path),
      `title=${JSON.stringify(state.title)} path=${state.path} booted=${state.booted}`,
    );
  }

  // 2. The screen actually rendered, not just the title. This reads Flutter's
  //    semantics tree, which is the only place browser-rendered text exists —
  //    the app draws into a canvas, so the DOM carries nothing until semantics
  //    is on. Each route gets its own fresh page: a background tab does not
  //    reliably honour the click that turns semantics on.
  for (const [route, marker] of [
    // The screen's own copy, as
    // `lib/presentation/notes/notes_screen.dart` says it. Ticket 0011 rewrote
    // this line when the list started searching both ways, and the expectation
    // went stale with it: a marker no build contains fails for the copy rather
    // than for the screen.
    ['/notes', 'Your notes, searched by word and by meaning at once.'],
    ['/ask', 'Ask your notebook'],
    // The directory's own copy, not the key form it used to hold: the form is
    // one page in now, and a marker that no longer exists on this screen would
    // fail for the copy rather than for the page.
    ['/settings', 'Configure your notebook.'],
    ['/settings/answer', 'Save key'],
  ]) {
    const v = await open(siteUrl(route));
    visits.push(v);
    await settle(v, null);
    const on = await enableSemantics(v);
    const state = await read(v);
    record(
      `the screen behind ${route} renders its own text`,
      on && state.text.includes(marker),
      on
        ? `rendered=${JSON.stringify(state.text.slice(0, 160))}`
        : 'the semantics tree did not activate, so the rendered text is UNVERIFIED',
    );
    await close(v);
    visits.pop();
  }

  // The screenshot is the human-readable half of that evidence.
  const shotDir = path.resolve(`${here}/../../docs`);
  if (process.env.SYNAPSE_WRITE_SHOTS === '1') {
    for (const [route, name] of [
      ['/ask', 'deep-link-ask'],
      ['/settings', 'deep-link-settings'],
    ]) {
      const v = await open(siteUrl(route));
      await settle(v, null);
      const shot = await v.send('Page.captureScreenshot', { format: 'png' });
      fs.writeFileSync(`${shotDir}/${name}.png`, Buffer.from(shot.data, 'base64'));
      console.log(`screenshot: ${shotDir}/${name}.png`);
      await close(v);
    }
  }

  // 3. An unknown deep link lands on the app, not an error page.
  const unknown = await open(siteUrl('/not-a-screen'));
  visits.push(unknown);
  const unknownState = await settle(unknown, 'Notes · Synapse');
  record(
    'an unknown deep link lands on the notes list',
    unknownState.title === 'Notes · Synapse' &&
      unknownState.path === shownPath('/notes') &&
      unknownState.booted,
    `title=${JSON.stringify(unknownState.title)} path=${unknownState.path}`,
  );

  // 4. Refresh on a non-default screen keeps it.
  const settings = visits.find((v) => v.url.endsWith('/settings'));
  const beforeReload = await read(settings);
  await settings.send('Page.reload', { ignoreCache: true });
  const afterReload = await settle(settings, 'Settings · Synapse');
  record(
    'a reload on /settings keeps Settings',
    afterReload.title === 'Settings · Synapse' &&
      afterReload.path === shownPath('/settings'),
    `before=${JSON.stringify(beforeReload.title)} after=${JSON.stringify(afterReload.title)} path=${afterReload.path}`,
  );

  // 5. The browser's own back and forward drive the router. Two real page loads
  //    put two entries on the history stack, and then the browser's buttons are
  //    the thing moving — which is the behaviour a reviewer means by "the back
  //    button works".
  const walk = await open(siteUrl('/notes'));
  visits.push(walk);
  await settle(walk, 'Notes · Synapse');
  await walk.send('Page.navigate', { url: siteUrl('/ask') });
  await settle(walk, 'Ask · Synapse');
  const historyLength = await evaluate(walk, 'history.length');

  await evaluate(walk, 'history.back()');
  const back = await settle(walk, 'Notes · Synapse');
  record(
    "the browser's back returns to the previous screen",
    back.title === 'Notes · Synapse' && back.path === shownPath('/notes'),
    `title=${JSON.stringify(back.title)} path=${back.path} historyLength=${historyLength}`,
  );

  await evaluate(walk, 'history.forward()');
  const forward = await settle(walk, 'Ask · Synapse');
  record(
    "the browser's forward returns to the next screen",
    forward.title === 'Ask · Synapse' && forward.path === shownPath('/ask'),
    `title=${JSON.stringify(forward.title)} path=${forward.path}`,
  );

  // 6. Nothing threw. This is the check the whole procedure exists for.
  const problems = [];
  const transcript = [];
  const storageLines = [];
  for (const v of visits) {
    for (const e of v.events) {
      if (e.method === 'Runtime.exceptionThrown') {
        problems.push(`${v.url} exception: ${e.params?.exceptionDetails?.text}`);
        transcript.push(`  [exception] ${e.params?.exceptionDetails?.text}`);
      } else if (e.method === 'Log.entryAdded') {
        const level = e.params?.entry?.level;
        const text = e.params?.entry?.text ?? '';
        transcript.push(`  [${level}] ${text}`);
        if (level === 'error' && !/favicon/i.test(text)) {
          problems.push(`${v.url} console error: ${text}`);
        }
      } else if (e.method === 'Runtime.consoleAPICalled') {
        const line = (e.params?.args ?? [])
          .map((a) => a.value ?? a.description ?? '')
          .join(' ');
        if (line.startsWith('synapse: storage mode')) storageLines.push(line);
        transcript.push(`  [${e.params?.type}] ${line}`);
      }
    }
  }
  record(
    'no uncaught exceptions and no console errors across every route',
    problems.length === 0,
    problems.length ? problems.join('\n      ') : `0 problems over ${visits.length} page loads`,
  );

  // The diagnostic line `lib/injection.dart` prints: the app reporting that it
  // opened a database, and which one. Its absence is the quiet failure.
  const persisted = storageLines.find((l) => /sharedIndexedDb/.test(l));
  record(
    'the app opened real browser storage, not the in-memory fallback',
    Boolean(persisted),
    persisted ?? `saw: ${JSON.stringify([...new Set(storageLines)])}`,
  );

  console.log('\n--- console transcript ---');
  console.log(transcript.length ? transcript.join('\n') : '  (nothing logged by any page)');
} finally {
  for (const v of visits) await close(v);
  chrome.kill('SIGKILL');
  server.close();
  fs.rmSync(userDataDir, { recursive: true, force: true });
}

const failed = results.filter((r) => !r.ok);
console.log(`\n${results.length - failed.length}/${results.length} browser checks passed`);
process.exit(failed.length ? 1 : 0);
