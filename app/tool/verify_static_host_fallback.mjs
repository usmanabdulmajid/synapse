#!/usr/bin/env node
// Static-host evidence for ticket 0021, and for the mount in ticket 0022.
//
// Ticket 0010's harness serves `build/web` with a **rewriting** server: an
// unknown path is answered with `index.html`, which is exactly what GitHub Pages
// does not do. Running a fallback against that server proves nothing, because
// the fallback is never reached.
//
// This serves the build the way a static host does — a request for a path that
// is not a file is answered with `404.html` and HTTP 404 — and then loads deep
// links through it in headless Chrome over the DevTools Protocol. The app that
// ends up on screen got there through `404.html`, and the checks below assert the
// address bar, the tab title and the rendered text of the result.
//
// It is deliberately strict about not being that other server:
//   * a 200 for an unknown path is a FAIL, not a pass, so this can never
//     silently degrade into the rewriting harness and look green;
//   * the served file is read back from the build directory, so it is the
//     artifact that would be published, not a copy under `web/`.
//
// ## The mount, and why it is the whole point of this file's second ticket
//
// GitHub Pages does not serve this app at the site root. `deploy-web.yml` builds
// with `--base-href "/${repo}/"`, so the app lives at `/synapse/` and a deep link
// arrives as `/synapse/notes/house`. A server that mounts the build at the root
// cannot tell that deployment from a root one — a root-mounted run passes whether
// or not the fallback knows where it is — so the run that matters is the one
// where the build is served under the sub-path its base href names.
//
// The mount therefore defaults to the base href **inside the build** rather than
// to `/`: the artifact and the mount cannot disagree by accident, the run
// asserts they agree, and a root run is asked for explicitly with a root build
// (see `app/README.md`).
//
// It is evidence for the *mechanism* and not for the deployment: that a
// published 404.html is what Pages serves for these paths, and that the
// repository's Pages settings allow it, is only knowable after a real deploy.
// `app/README.md` says which of the tickets' criteria that leaves open.
//
// Usage: node tool/verify_static_host_fallback.mjs [buildDir] [port] [mount]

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

if (!fs.existsSync(path.join(buildDir, 'index.html'))) {
  console.error(
    `no index.html in ${buildDir}\n` +
      'There is no web build there to serve or to read a base href from. ' +
      'Build first: `flutter build web --release --base-href "/<repo>/"`.',
  );
  process.exit(2);
}
if (!fs.existsSync(path.join(buildDir, '404.html'))) {
  console.error(
    `no 404.html in ${buildDir}\n` +
      'A static host has nothing to serve for an unknown path without it. ' +
      'Build first: `flutter build web --release`.',
  );
  process.exit(2);
}

const baseHref = normalizeMount(baseHrefOf(buildDir));
const mount = normalizeMount(process.argv[4] ?? baseHref);
/** The mount without its trailing slash: `/synapse`, or the empty string. */
const mountPrefix = mount === '/' ? '' : mount.slice(0, -1);
/** The URL a route is requested at, through the mount. */
const siteUrl = (route, atPort = port) =>
  `http://127.0.0.1:${atPort}${mountPrefix}${route}`;
/** What the address bar must hold for that route: the mount is part of the link. */
const shownPath = (route) => `${mountPrefix}${route}`;

/**
 * Serves the build the way a static host does, with no rewrite rule: the file
 * that exists, the `index.html` of a directory that exists, or `404.html` with a
 * 404. This is the behaviour under test, so it is asserted rather than trusted —
 * `served` records every answer and the checks below read it back.
 *
 * The build is served *under* `mount`, and nothing else is served at all: a
 * request outside it is another site's problem, which is what the root of a
 * `/<repo>/` deploy is. That distinction is the ticket — a fallback that
 * redirects to `/` lands there, and the checks below say so instead of serving
 * it the app by accident.
 *
 * The directory rule matters: the app's entry point is a directory request
 * (`/<repo>/`), and a server that 404'd it would make this harness fail for a
 * reason that has nothing to do with the fallback.
 *
 * `withholdEntryPoint` serves the same build as if `index.html` were missing
 * from the deployment. That is the deliberate break for the loop guard: with no
 * entry point to hand the browser to, the fallback has to say so once rather
 * than ask for itself forever.
 */
function serve({ atPort, withholdEntryPoint = false }) {
  const served = [];
  const server = http.createServer((req, res) => {
    const urlPath = decodeURIComponent(req.url.split('?')[0]);
    const inMount =
      mount === '/' ||
      urlPath === mountPrefix ||
      urlPath.startsWith(mount);
    let file = null;
    if (inMount) {
      const relative = urlPath.slice(mountPrefix.length) || '/';
      const candidate = path.resolve(buildDir, `.${relative}`);
      // A path that climbs out of the build is not this deployment's file.
      const inside =
        candidate === buildDir || candidate.startsWith(`${buildDir}${path.sep}`);
      if (inside) {
        if (relative === '/' || relative.endsWith('/')) {
          file = path.join(candidate, 'index.html');
        } else if (
          fs.existsSync(candidate) &&
          fs.statSync(candidate).isFile()
        ) {
          file = candidate;
        } else if (
          fs.existsSync(candidate) &&
          fs.statSync(candidate).isDirectory()
        ) {
          file = path.join(candidate, 'index.html');
        }
      }
    }
    if (file && withholdEntryPoint && path.basename(file) === 'index.html') {
      file = null;
    }

    const found = Boolean(file) && fs.existsSync(file);
    const servedFile = found ? file : path.join(buildDir, '404.html');
    const status = found ? 200 : 404;
    served.push({
      url: req.url,
      status,
      // null: not this deployment's file at all — a request outside the mount.
      file: found ? path.relative(buildDir, servedFile) : inMount ? '404.html' : null,
    });
    res.writeHead(status, {
      'content-type': inMount
        ? MIME[path.extname(servedFile)] ?? 'application/octet-stream'
        : 'text/plain',
      'cache-control': 'no-store',
    });
    if (inMount) {
      fs.createReadStream(servedFile).pipe(res);
    } else {
      res.end(`nothing is served at ${urlPath} on this host\n`);
    }
  });
  return new Promise((resolve) =>
    server.listen(atPort, '127.0.0.1', () => resolve({ server, served })),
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

// The same read for a page that never boots: the fallback's own message, which
// is plain DOM rather than a Flutter canvas.
const READ_PLAIN_JS = `(() => {
  return JSON.stringify({
    title: document.title,
    href: location.pathname + location.search + location.hash,
    body: (document.body ? document.body.textContent : '')
      .replace(/\\s+/g, ' ')
      .trim(),
    booted: !!document.querySelector('flutter-view, flt-glass-pane, flt-scene-host'),
  });
})()`;

async function readExpression(v, expression) {
  const { result } = await v.send('Runtime.evaluate', {
    expression,
    returnByValue: true,
  });
  return JSON.parse(result.value);
}

const read = (v) => readExpression(v, READ_JS);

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

/** The page opened against a deployment deliberately missing its entry point. */
let deliberatelyBroken = null;

// ---------------------------------------------------------------------- main
const fallback = path.join(buildDir, '404.html');
const sourceFallback = fs.readFileSync(fallback, 'utf8');
const sourceFile = path.resolve(`${here}/../web/404.html`);
const committedFallback = fs.existsSync(sourceFile)
  ? fs.readFileSync(sourceFile, 'utf8')
  : null;

const { server, served } = await serve({ atPort: port });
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
    `static host: ${buildDir}\n` +
    `mounted at ${mount} on http://127.0.0.1:${port} (no rewrite; 404.html + 404)\n`,
);

try {
  // The mount is the thing under test, so first: the build under test is the one
  // that was made for it. A root-mounted run of a sub-path build (or the
  // reverse) loads the app's assets from a path that does not exist, which would
  // make every check below fail for a reason that is not the fallback — or, worse
  // for the sub-path case, pass while proving nothing.
  record(
    'the mount under test is the one the build was made for',
    baseHref === mount,
    `mount=${mount} baseHref in index.html=${baseHref}`,
  );

  // The premise. If the server answered an unknown path with index.html this
  // would be the 0010 harness again, and every check below would be vacuous.
  // The path is *under the mount*, which is the case that a root-mounted run
  // cannot reach.
  const probePath = '/notes';
  const probe = await fetch(siteUrl(probePath));
  const probeBody = await probe.text();
  record(
    `the server answers an unknown path under ${mount} with 404.html and HTTP 404`,
    probe.status === 404 && probeBody === committedFallback,
    `path=${shownPath(probePath)} status=${probe.status} ` +
      `body is web/404.html=${probeBody === committedFallback} bytes=${probeBody.length}`,
  );

  // The published copy is the one under `web/`. `flutter build web` copies the
  // directory wholesale, so this is what pins the artifact that would be
  // deployed to the file this repository reviews — a hand-edited `build/` would
  // otherwise pass every check below while shipping something else.
  record(
    'the fallback in the build output is the one committed under web/',
    committedFallback !== null && committedFallback === sourceFallback,
    committedFallback === null
      ? `web/404.html is missing beside ${fallback}`
      : `build 404.html is byte-identical to web/404.html (${sourceFallback.length} bytes)`,
  );

  // A deep link, and the citation-span query the ticket is about. The href
  // compared is the whole address bar — mount, path *and* query — because "the
  // link still reads as the screen it opens" is what is being checked, and under
  // a sub-path the mount is part of that link.
  for (const [route, title, marker] of [
    ['/ask', 'Ask · Synapse', 'Ask your notebook'],
    ['/notes/anything-at-all?start=10&end=20', 'Note · Synapse', null],
    ['/settings', 'Settings · Synapse', 'Configure your notebook.'],
    // A page under the directory is a deep link too, and it is the case the
    // fallback has to serve a second path segment for.
    ['/settings/data', 'Notebook & data · Synapse', 'Backup & restore'],
  ]) {
    const v = await open(siteUrl(route));
    const state = await settle(v, title, shownPath(route));
    record(
      `${shownPath(route)} opens through the fallback with its location intact`,
      state.title === title && state.href === shownPath(route) && state.booted,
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
        `the screen behind ${shownPath(route)} rendered, not just its title`,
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
  // the entry point — the app got to the screen through the fallback, not around
  // it.
  const sawFallbackForDeepPath = served.some(
    (s) => s.url.startsWith(shownPath('/ask')) && s.status === 404 && s.file === '404.html',
  );
  const sawEntryPoint = served.some(
    (s) => s.status === 200 && s.file === 'index.html',
  );
  record(
    'the deep link was served the fallback, and the app was served the entry point',
    sawFallbackForDeepPath && sawEntryPoint,
    `404.html served for ${shownPath('/ask')}=${sawFallbackForDeepPath}, index.html served=${sawEntryPoint}`,
  );

  // The ticket, as one assertion: the fallback asked for the entry point *under
  // the mount* and never at the site root. A fallback that sends the browser to
  // `/` fails here, which is exactly the bug this harness exists to catch — and
  // it cannot be caught by a run that mounts the build at the root.
  const outside = served.filter(
    (s) => s.file === null && !/favicon/i.test(s.url),
  );
  record(
    `the fallback never leaves ${mount} for the site root`,
    outside.length === 0 &&
      served.some((s) => s.url.startsWith(`${mount}index.html`) && s.status === 200),
    outside.length === 0
      ? `every request stayed under ${mount}; entry point asked for at ${mount}index.html`
      : `requests outside the mount: ${outside.map((s) => `${s.url} -> ${s.status}`).join(', ')}`,
  );

  // A second load of a deep link, with its own target: the fallback is not a
  // one-shot and nothing it leaves behind is what makes the next one work.
  const again = await open(siteUrl('/notes/anything-at-all?start=10&end=20'));
  const againState = await settle(
    again,
    'Note · Synapse',
    shownPath('/notes/anything-at-all?start=10&end=20'),
  );
  record(
    'the fallback works on a fresh load, and a citation span rides along',
    againState.href === shownPath('/notes/anything-at-all?start=10&end=20') &&
      againState.booted,
    `href=${JSON.stringify(againState.href)} title=${JSON.stringify(againState.title)}`,
  );

  // The same build, served as if the deployment had no entry point at all. The
  // fallback's guard is the only thing between a missing index.html and an
  // infinite redirect, so it is verified by breaking the deployment rather than
  // by reading the code.
  const mutant = await serve({ atPort: port + 1, withholdEntryPoint: true });
  const broken = await open(siteUrl('/notes', port + 1));
  // The console check below reads every page opened this run, and this one is
  // served a 404 on purpose: Chrome logs that, and it is the point rather than a
  // problem. Everything else it might do is still checked.
  deliberatelyBroken = broken;
  let guarded = null;
  const guardDeadline = Date.now() + 15000;
  while (Date.now() < guardDeadline) {
    try {
      guarded = await readExpression(broken, READ_PLAIN_JS);
      if (!guarded.booted && /could not load/.test(guarded.body)) break;
    } catch {
      // Target still coming up.
    }
    await sleep(300);
  }
  const entryPointRequests = mutant.served.filter((s) =>
    s.url.startsWith(`${mount}index.html`),
  ).length;
  record(
    'with the entry point withheld, the fallback says so once instead of looping',
    Boolean(guarded) &&
      /could not load/.test(guarded.body) &&
      guarded.href.startsWith(shownPath('/index.html')) &&
      entryPointRequests === 1,
    guarded === null
      ? 'the fallback page never answered'
      : `stopped at ${guarded.href} after ${entryPointRequests} request(s) for ` +
        `${shownPath('/index.html')} body=${JSON.stringify(guarded.body.slice(0, 120))}`,
  );
  await close(broken);
  mutant.server.close();

  // Nothing threw on the way through. The restorer runs before the framework and
  // touches history, which is exactly where a quiet error would hide.
  const problems = [];
  const watched = opened.filter((v) => v !== deliberatelyBroken);
  for (const v of watched) {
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
    problems.length
      ? problems.join('\n      ')
      : `0 problems over ${watched.length} page loads, excluding the ` +
        'withheld-entry-point page whose 404 is the point',
  );
} finally {
  for (const v of opened) await close(v);
  chrome.kill('SIGKILL');
  server.close();
  fs.rmSync(userDataDir, { recursive: true, force: true });
}

const failed = results.filter((r) => !r.ok);
console.log(
  `\n${results.length - failed.length}/${results.length} static-host checks passed ` +
    `(mount ${mount}${mount === baseHref ? '' : `, build made for ${baseHref}`})`,
);
process.exit(failed.length ? 1 : 0);
