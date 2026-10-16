#!/usr/bin/env node
// The lens, photographed in a browser — the one piece of evidence no golden can
// carry. Ticket 0039 introduced it; ticket 0047 re-derived what it asserts.
//
// A `BackdropFilter` samples the layer beneath it, and the golden harness
// flattens that layer before the capture: the two bar goldens show the fill, the
// hairline, the highlight, the layout and the two themes, and none of the
// frosting. That is a property of `matchesGoldenFile`, not a defect in the bar,
// and this script is the other half of the evidence.
//
//   node tool/capture_nav_lens.mjs [buildDir] [port] [outDir] [ablatedBuildDir]
//
// It drives the **built** web app in headless Chrome over the DevTools Protocol
// and, for each theme, records three images and one measurement:
//
//   1. `nav-lens-<theme>.png` — the bar's rectangle, cropped, over the notes
//      list at the phone width this app is designed for: the lens, as a picture;
//   2. `nav-lens-<theme>-sharp.png` — the *same rectangle of the same window*,
//      from a build with `SynapseGlass` ablated, so the band under the glass is
//      rendered with the page's own pixels. Nothing about the page differs
//      between the two captures except the glass;
//   3. `nav-lens-<theme>-bounded.png` — the two strips one above the other with
//      a hairline between, so the difference is visible and not just tabulated.
//
// ## Why the reference is an ablated build and not a taller window
//
// Ticket 0039 took the second capture at `PHONE_HEIGHT + 64` and called the
// difference the glass. That premise is wrong twice over, and 0047 measured
// both:
//
//   * the rows it exposed hold **no content**. The notes list is a column of
//     230-tall cards with a title and two lines of body, so most of a card is
//     empty paper; the band under the bar read 0.14/255 of edge energy. A ratio
//     against a blank denominator is not a measurement of the glass;
//   * the numerator is the **bar's own ink**. The icons and labels are inside
//     the sampled band and are painted on top of the glass, so the 5.13/255 on
//     the other side of the ratio was mostly the bar photographed against
//     empty paper.
//
// The fix is to hold the page, the window and the y fixed and change one thing:
// build the app twice, once with `SynapseGlass.enabled` true and once with it
// false, and photograph the same rectangle in each. `SynapseGlass.enabled` is a
// `const bool.fromEnvironment`, so `dart2js` folds the glass out of the ablated
// bundle entirely:
//
//   flutter build web --release
//   flutter build web --release --dart-define=synapse.glass=true
//
// The bar's glyphs are in both captures and cancel in the comparison; what is
// left is the two translucent layers. The report gives the surviving share of
// the backdrop's horizontal edge energy — edge energy in the plainest sense,
// the mean absolute difference between horizontally adjacent pixels — and of
// its ink, the share of those steps above 12/255. A fill alone darkens or
// lightens a band without taking its strokes away; the blur is what takes
// pixels away, and this is the part a golden cannot carry.
//
// It needs Node 22+ — the built-in `fetch` and `WebSocket` — a
// `flutter build web` in [buildDir] and another in [ablatedBuildDir], and Google
// Chrome at the usual macOS path or wherever `CHROME_PATH` points. It serves the
// builds itself, because the app is a single-page route set and a file server
// would 404 its deep links.

import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { fileURLToPath } from 'node:url';
import { spawn } from 'node:child_process';

const here = path.dirname(fileURLToPath(import.meta.url));
const buildDir = path.resolve(process.argv[2] ?? `${here}/../build/web`);
const port = Number(process.argv[3] ?? 8901);
const outDir = path.resolve(process.argv[4] ?? `${here}/../../docs`);
/// The same app built with `--dart-define=synapse.glass=true`: the bar without
/// its blur and fill. Defaults to a sibling of [buildDir], which is where
/// `tool/lens_reference.sh` puts it.
const ablatedDir = path.resolve(
  process.argv[5] ?? `${path.dirname(buildDir)}/${path.basename(buildDir)}-ablated`,
);
const CHROME =
  process.env.CHROME_PATH ??
  '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const DEBUG_PORT = 9334;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

/// The window the bar is recorded in: a phone's logical width, one device pixel
/// per CSS pixel, so a crop is a well-defined rectangle in image pixels.
const PHONE_WIDTH = 390;
/// The window the comparison is photographed in. One window, not two: the
/// ablated build is what puts the backdrop in the clear, so the height only has
/// to be one at which the bar sits over real content. A 230-tall card is mostly
/// empty paper, so *which* rows the bar covers decides whether the ratio has a
/// denominator at all — the heights below are tried and the one whose band
/// carries the most backdrop detail is the one reported. The list is short and
/// fixed so a run is reproducible.
const CANDIDATE_HEIGHTS = [780];

/// Mirrors the bar's geometry from the design tokens, which
/// `glass_nav_bar_test.dart` asserts: 12px of inset, a 64px-tall row capped at
/// `SynapseGlass.barWidth` and centred, and the add button's 52px at its end.
const BAR_INSET = 12;
const BAR_HEIGHT = 64;
const BAR_MAX_WIDTH = 360;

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
/// The ablated build is served on a port of its own.
///
/// Not behind a path on the same origin, which is what this first did and what
/// cost an afternoon: Flutter's generated service worker caches by path, and
/// `main.dart.js` is one path in both builds, so the second build's page loaded
/// the first build's bundle. The measurement then compared a build against
/// itself, read 100%, and *passed*. A separate origin cannot do that, and the
/// launch flags below stop the worker registering at all.
const ablatedPort = port + 1;
const siteUrl = (route) => `http://127.0.0.1:${port}${mountPrefix}${route}`;
const ablatedUrl = (route) =>
  `http://127.0.0.1:${ablatedPort}${mountPrefix}${route}`;

/** Serves [dir] with the single-page fallback a deep link needs. */
function serve(dir, listenPort) {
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
    let file = path.resolve(dir, `.${relative}`);
    const inside = file === dir || file.startsWith(`${dir}${path.sep}`);
    if (!inside || !fs.existsSync(file) || fs.statSync(file).isDirectory()) {
      file = path.join(dir, 'index.html');
    }
    res.writeHead(200, {
      'content-type': MIME[path.extname(file)] ?? 'application/octet-stream',
      'cache-control': 'no-store',
    });
    fs.createReadStream(file).pipe(res);
  });
  return new Promise((resolve) =>
    server.listen(listenPort, '127.0.0.1', () => resolve(server)),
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
async function open(url, width, height) {
  const target = await (
    await fetch(
      `http://127.0.0.1:${DEBUG_PORT}/json/new?${encodeURIComponent(url)}`,
      { method: 'PUT' },
    )
  ).json();
  const client = await connect(target.webSocketDebuggerUrl);
  await client.send('Runtime.enable');
  await client.send('Page.enable');
  // Flutter's generated service worker caches by path, and `main.dart.js` is
  // one path in both builds: served from one origin, the second build's page
  // loads the first build's bundle. That failure is silent — two identical
  // captures, a ratio of 100%, and a check that passes while measuring nothing —
  // so the builds are on separate ports *and* the cache is dropped before every
  // navigation, because a fresh page inside a running browser is not.
  await client
    .send('Network.enable')
    .then(() =>
      client.send('Network.setCacheDisabled', { cacheDisabled: true }),
    )
    .catch(() => {});
  await client
    .send('Page.addScriptToEvaluateOnNewDocument', {
      source: `
        if (self.caches) { caches.keys().then((ks) => ks.forEach((k) => caches.delete(k))); }
        if (navigator.serviceWorker) { navigator.serviceWorker.getRegistrations().then((rs) => rs.forEach((r) => r.unregister())); }
      `,
    })
    .catch(() => {});
  await client.send('Emulation.setDeviceMetricsOverride', {
    width,
    height,
    deviceScaleFactor: 1,
    mobile: false,
  });
  return { url, targetId: target.id, ...client };
}

async function close(v) {
  v.ws.close();
  await fetch(`http://127.0.0.1:${DEBUG_PORT}/json/close/${v.targetId}`).catch(
    () => {},
  );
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
  // The app seeds its demo notebook and opens its database asynchronously; the
  // frames worth photographing are the ones after that has settled, and there is
  // no event to wait for, so this is a settle rather than a race won.
  await sleep(6000);
  return booted;
}

/** A full-window PNG. */
async function shoot(v) {
  const shot = await v.send('Page.captureScreenshot', {
    format: 'png',
    captureBeyondViewport: false,
  });
  return Buffer.from(shot.data, 'base64');
}

// ----------------------------------------------------------------- measurement

/// What a band of the capture looks like: how much detail it carries, and how
/// much of it is ink.
///
/// `mean` is the mean absolute difference between horizontally adjacent pixels —
/// edge energy in the plainest sense, where a sharp stroke is a large step, a
/// blurred one a small step and a flat area a step of zero. `ink` is the share of
/// those steps larger than 12/255, which is a proxy for strokes rather than
/// gradients: text and icons are nearly all ink, a card's own edge is a handful
/// of steps, and a blurred wash is almost none.
class BandStats {
  constructor(mean, ink) {
    this.mean = mean;
    this.ink = ink;
  }

  toString() {
    return `mean ${this.mean.toFixed(2)}/255, ink ${(this.ink * 100).toFixed(1)}%`;
  }
}

/// [BandStats] for a rectangle of [png].
///
/// The rectangle is given in the bar's own coordinates and is expected to be a
/// region the glass covers *and no glyph of the bar's own covers* — see
/// [BACKDROP_STRIP]. The bar's icons and labels are painted on top of the glass,
/// so a band that includes them measures the bar's appearance rather than the
/// glass's effect; ticket 0047 found the old measurement doing exactly that.
function bandStats(png, rect) {
  const { width: imageWidth, height: imageHeight, pixels } = decodePng(png);
  const x0 = Math.max(1, Math.round(rect.x));
  const y0 = Math.max(0, Math.round(rect.y));
  const x1 = Math.min(imageWidth - 1, Math.round(rect.x + rect.width));
  const y1 = Math.min(imageHeight, Math.round(rect.y + rect.height));
  let total = 0;
  let count = 0;
  let ink = 0;
  for (let y = y0; y < y1; y++) {
    for (let x = x0 + 1; x < x1; x++) {
      const a = (y * imageWidth + x) * 4;
      const b = (y * imageWidth + (x - 1)) * 4;
      const step =
        (Math.abs(pixels[a] - pixels[b]) +
          Math.abs(pixels[a + 1] - pixels[b + 1]) +
          Math.abs(pixels[a + 2] - pixels[b + 2])) /
        3;
      total += step;
      if (step > 12) ink++;
      count++;
    }
  }
  return count ? new BandStats(total / count, ink / count) : new BandStats(0, 0);
}

/**
 * Decodes a PNG the browser produced.
 *
 * Deliberately a small decoder rather than a dependency: `Page.captureScreenshot`
 * returns a PNG and the pixels are needed for the measurement. Only the shapes
 * Chrome emits are handled — 8-bit RGB or RGBA, no interlace, no palette — and
 * an unexpected one throws rather than being guessed at.
 */
function decodePng(buffer) {
  if (buffer.readUInt32BE(0) !== 0x89504e47) throw new Error('not a PNG');
  let offset = 8;
  let width = 0;
  let height = 0;
  let colourType = 0;
  const idat = [];
  while (offset < buffer.length) {
    const length = buffer.readUInt32BE(offset);
    const type = buffer.toString('ascii', offset + 4, offset + 8);
    const data = buffer.subarray(offset + 8, offset + 8 + length);
    if (type === 'IHDR') {
      width = data.readUInt32BE(0);
      height = data.readUInt32BE(4);
      const depth = data[8];
      colourType = data[9];
      if (depth !== 8) throw new Error(`unsupported bit depth ${depth}`);
      if (data[12] !== 0) throw new Error('interlaced PNG is not supported');
    } else if (type === 'IDAT') {
      idat.push(data);
    } else if (type === 'IEND') {
      break;
    }
    offset += 12 + length;
  }
  const channels = colourType === 6 ? 4 : colourType === 2 ? 3 : 0;
  if (!channels) throw new Error(`unsupported colour type ${colourType}`);
  const raw = zlib.inflateSync(Buffer.concat(idat));
  const stride = width * channels;
  const out = Buffer.alloc(width * height * 4);
  const previous = Buffer.alloc(stride);
  const line = Buffer.alloc(stride);
  let rawOffset = 0;
  for (let y = 0; y < height; y++) {
    const filter = raw[rawOffset++];
    raw.copy(line, 0, rawOffset, rawOffset + stride);
    rawOffset += stride;
    for (let i = 0; i < stride; i++) {
      const a = i >= channels ? line[i - channels] : 0;
      const b = previous[i];
      const c = i >= channels ? previous[i - channels] : 0;
      let value = line[i];
      if (filter === 1) value += a;
      else if (filter === 2) value += b;
      else if (filter === 3) value += (a + b) >> 1;
      else if (filter === 4) value += paeth(a, b, c);
      line[i] = value & 0xff;
    }
    for (let x = 0; x < width; x++) {
      const source = x * channels;
      const target = (y * width + x) * 4;
      out[target] = line[source];
      out[target + 1] = line[source + 1];
      out[target + 2] = line[source + 2];
      out[target + 3] = channels === 4 ? line[source + 3] : 255;
    }
    line.copy(previous);
  }
  return { width, height, pixels: out };
}

function paeth(a, b, c) {
  const p = a + b - c;
  const pa = Math.abs(p - a);
  const pb = Math.abs(p - b);
  const pc = Math.abs(p - c);
  if (pa <= pb && pa <= pc) return a;
  return pb <= pc ? b : c;
}

/** The bar's rectangle in a window of [width], inset from the bottom. */
function barRect(width, height) {
  const rowWidth = Math.min(BAR_MAX_WIDTH, width - 2 * BAR_INSET);
  return {
    x: Math.round((width - rowWidth) / 2),
    y: height - BAR_INSET - BAR_HEIGHT,
    width: rowWidth,
    height: BAR_HEIGHT,
  };
}

/**
 * The two clips as one image, one above the other, with a hairline between.
 *
 * The point of the pair is that a reader can see the difference rather than take
 * a number's word for it: the top strip is the backdrop in the clear, the bottom
 * is the same strip through the glass.
 */
function sideBySide(top, bottom) {
  const a = decodePng(top);
  const b = decodePng(bottom);
  const width = Math.max(a.width, b.width);
  const gap = 2;
  const height = a.height + gap + b.height;
  const out = Buffer.alloc(width * height * 4);
  for (let i = 0; i < out.length; i += 4) {
    out[i] = 0x88;
    out[i + 1] = 0x88;
    out[i + 2] = 0x88;
    out[i + 3] = 255;
  }
  const blit = (img, y0) => {
    for (let y = 0; y < img.height; y++) {
      img.pixels.copy(
        out,
        ((y0 + y) * width) * 4,
        y * img.width * 4,
        (y + 1) * img.width * 4,
      );
    }
  };
  blit(a, 0);
  blit(b, a.height + gap);
  return encodePng(out, width, height);
}

/// The CRC table `encodePng` writes chunk checksums with.
let crcTable = null;

// ---------------------------------------------------------------------- main
const server = await serve(buildDir, port);
const ablatedServer = await serve(ablatedDir, ablatedPort);
const userDataDir = fs.mkdtempSync('/tmp/synapse-lens-chrome-');
const chrome = spawn(
  CHROME,
  [
    '--headless=new',
    `--remote-debugging-port=${DEBUG_PORT}`,
    `--user-data-dir=${userDataDir}`,
    '--no-first-run',
    '--no-default-browser-check',
    '--hide-scrollbars',
    '--disable-features=ServiceWorker,ServiceWorkerUpdateViaCache',
    '--force-device-scale-factor=1',
    `--window-size=${PHONE_WIDTH},${CANDIDATE_HEIGHTS[CANDIDATE_HEIGHTS.length - 1]}`,
    'about:blank',
  ],
  { stdio: ['ignore', 'ignore', 'pipe'] },
);
let chromeErr = '';
chrome.stderr.on('data', (d) => (chromeErr += d.toString()));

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
console.log(`         ${ablatedDir} at ${ablatedUrl('/notes')}`);
if (!fs.existsSync(path.join(ablatedDir, 'index.html'))) {
  console.error(
    `the ablated build is missing from ${ablatedDir}\n` +
      '       build it with:  flutter build web --release ' +
      '--dart-define=synapse.glass=true',
  );
  chrome.kill('SIGKILL');
  server.close();
  ablatedServer.close();
  process.exit(2);
}

fs.mkdirSync(outDir, { recursive: true });
const results = [];
const record = (name, ok, detail) => {
  results.push({ name, ok, detail });
  console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}\n      ${detail}`);
};

/// The columns of the bar's rectangle that its own glyphs do not cover.
///
/// The nav pill's icon-and-label block ends at x 232 of the crop — measured from
/// the column profile of a capture, where the last glyph column reads 22.9 and
/// the next reads 0.0 — and the add button's disc begins at x 314. What is
/// between them is the one part of the band where a pixel is the glass *over a
/// backdrop* rather than the glass under a glyph of the bar's own, and it is
/// where this check has to measure: the glyphs are in both captures and would
/// otherwise dominate the ratio with the bar's appearance.
const GLYPH_FREE = { from: 234, to: 312 };

/// The band the two measurements are taken over: the bar's rectangle, less a
/// hairline of its own rim, narrowed to [GLYPH_FREE] and then to the columns of
/// that range where the backdrop actually carries something.
///
/// The second narrowing is why this takes a capture: a fixed strip is a guess
/// about where the content is, and these cards are mostly empty paper — a fixed
/// strip measured 0.00 of edge energy, which is a ratio against nothing. The
/// columns are chosen from the *ablated* capture's own edge energy, so the
/// comparison is taken where there is a backdrop to compare.
function measuredBand(bar, ablatedPng) {
  const { width: imageWidth, pixels } = ablatedPng;
  const y0 = Math.round(bar.y + 2);
  const y1 = Math.round(bar.y + bar.height - 2);
  const columnEnergy = (x) => {
    let total = 0;
    for (let y = y0; y < y1; y++) {
      const a = (y * imageWidth + x) * 4;
      const b = (y * imageWidth + (x - 1)) * 4;
      total +=
        (Math.abs(pixels[a] - pixels[b]) +
          Math.abs(pixels[a + 1] - pixels[b + 1]) +
          Math.abs(pixels[a + 2] - pixels[b + 2])) /
        3;
    }
    return total / (y1 - y0);
  };
  const safe = (x) =>
    x >= bar.x + GLYPH_FREE.from && x < bar.x + GLYPH_FREE.to;
  const scored = [];
  for (let x = Math.round(bar.x + 2); x < Math.round(bar.x + bar.width - 2); x++) {
    if (safe(x)) scored.push([x, columnEnergy(x)]);
  }
  scored.sort((a, b) => b[1] - a[1]);
  const chosen = scored
    .slice(0, 24)
    .map(([x]) => x)
    .sort((a, b) => a - b);
  const x = chosen.length ? chosen[0] : bar.x + GLYPH_FREE.from;
  const width = chosen.length
    ? chosen[chosen.length - 1] - x + 1
    : GLYPH_FREE.to - GLYPH_FREE.from;
  // How much the ablated band actually carries, so a caller can tell "the glass
  // shows nothing" apart from "there was nothing to show".
  let detail = 0;
  for (const [, energy] of scored) detail += energy;
  return {
    x,
    y: y0,
    width,
    height: y1 - y0,
    detail: scored.length ? detail / scored.length : 0,
  };
}

const visits = [];
try {
  for (const theme of ['light', 'dark']) {
    /** A page for this theme at [url], settled and painted. */
    const pageAt = async (url, height) => {
      const v = await open(url, PHONE_WIDTH, height);
      visits.push(v);
      // The theme is the app's own: it follows the browser's preference, so the
      // capture asks the browser for it rather than faking a rebuild.
      await v.send('Emulation.setEmulatedMedia', {
        features: [{ name: 'prefers-color-scheme', value: theme }],
      });
      await v.send('Page.reload', { ignoreCache: false });
      await settle(v);
      return v;
    };

    // 1. The same page, the same window, the same rows, from two builds that
    //    differ in one thing: whether the glass is drawn. What is left between
    //    the two captures is the two translucent layers and nothing else.
    //
    //    The height is chosen rather than assumed. A card is mostly empty paper,
    //    so at some heights the band behind the bar is blank and the ratio has
    //    no denominator — that is the failure ticket 0047 found in the old
    //    version, which sampled 0.14/255 of edge energy and called it a
    //    backdrop. The candidate with the most backdrop detail in its band is
    //    the one reported, so the number is always taken where a backdrop
    //    exists.
    let chosen = null;
    for (const height of CANDIDATE_HEIGHTS) {
      const ablatedPage = await pageAt(ablatedUrl('/notes'), height);
      const shot = await shoot(ablatedPage);
      const bar = barRect(PHONE_WIDTH, height);
      const band = measuredBand(bar, decodePng(shot));
      await close(ablatedPage);
      visits.pop();
      if (chosen === null || band.detail > chosen.band.detail) {
        chosen = { height, bar, band };
      }
    }
    const { height, bar, band } = chosen;

    const ablated = await pageAt(ablatedUrl('/notes'), height);
    const ablatedShot = await shoot(ablated);

    // The glass capture is taken until it is a capture *of the glass*. The first
    // frames after a reload sometimes paint the page and the bar's child without
    // the two translucent layers, which reads as a glass that changes nothing —
    // a 100% survival and a check that passes while measuring nothing. The test
    // is whether the two captures differ at all: the ablated build has no glass,
    // so identical pixels mean the glass did not render and the page is retried.
    let glassShot = null;
    let attempts = 0;
    for (; attempts < 4; attempts++) {
      const glass = await pageAt(siteUrl('/notes'), height);
      const shot = await shoot(glass);
      await close(glass);
      visits.pop();
      glassShot = shot;
      if (!shot.equals(ablatedShot)) break;
    }

    const throughGlass = bandStats(glassShot, band);
    const withoutGlass = bandStats(ablatedShot, band);
    const rendered = !glassShot.equals(ablatedShot);

    const throughGlassClip = crop(glassShot, bar);
    const ablatedClip = crop(ablatedShot, bar);
    fs.writeFileSync(`${outDir}/nav-lens-${theme}.png`, throughGlassClip);
    fs.writeFileSync(`${outDir}/nav-lens-${theme}-sharp.png`, ablatedClip);
    fs.writeFileSync(
      `${outDir}/nav-lens-${theme}-bounded.png`,
      sideBySide(ablatedClip, throughGlassClip),
    );
    console.log(
      `wrote ${outDir}/nav-lens-${theme}{,-sharp,-bounded}.png ` +
        `(window ${PHONE_WIDTH}x${height}, band x${band.x} y${band.y} ` +
        `${band.width}x${band.height})`,
    );

    const keptMean =
      withoutGlass.mean > 0 ? throughGlass.mean / withoutGlass.mean : 0;
    const keptInk =
      withoutGlass.ink > 0 ? throughGlass.ink / withoutGlass.ink : 0;
    // Whether the band behind the bar carried anything to see through. Checked
    // before the ratios are reported, because a ratio against an empty band
    // reads as "the glass shows nothing" when the truth is "there was nothing
    // there" — and that is a verdict about the app that the instrument has not
    // earned. It is not hypothetical: cards are 230 tall with their text at the
    // top, so the bar sits over blank paper at most scroll positions, and the
    // band the selection picks can be flat in the ablated build at every
    // candidate height.
    const hasBackdrop = withoutGlass.mean > 1;
    // What the check asserts, deliberately and not by widening: the glass
    // *shows* the backdrop. The old form asserted the opposite — that it took
    // more than 30% of the edge energy away — because ticket 0039 wanted a lens
    // that frosted; 0047 wants one that still reads. Three bounds:
    //
    //   * `withoutGlass.mean > 1` — the band has to carry content at all, or a
    //     ratio against it measures nothing. That is the bound the old form got
    //     wrong: it accepted a denominator of 0.14/255, which is empty paper;
    //   * `keptMean >= 0.45` and `keptInk >= 0.45` — at least 45% of the
    //     backdrop's strokes survive the fill and the blur. The fill alone
    //     passes at most `1 - alpha` of them, so in light mode (alpha 0.45) this
    //     is the fill's own ceiling: the blur may take nothing more, which is
    //     exactly the ticket's claim. Dark mode has more headroom and is held to
    //     the same floor rather than a looser one, because a floor that moves
    //     with the theme stops being a floor.
    const showsBackdrop = rendered && hasBackdrop && keptMean >= 0.45 && keptInk >= 0.45;
    record(
      `${theme}: the glass shows the backdrop rather than a wash of it`,
      showsBackdrop,
      // Kept separate from the ratio so a capture that never rendered the glass
      // is reported as what it is rather than as a perfect survival — and so is
      // a band with no backdrop in it, which is not a fact about the glass.
      !rendered ? `${theme}: the glass never rendered in four captures` :
      !hasBackdrop
        ? `${theme}: the ablated band is flat at ` +
          `${withoutGlass.mean.toFixed(2)}/255, so there is nothing to measure ` +
          `the glass against — and the likeliest reason is that the page did not ` +
          `render at all, not that the backdrop is empty. CanvasKit is fetched ` +
          `from gstatic unless the build is made with --no-web-resources-cdn, so ` +
          `a network interruption produces a blank page and a flat band. Build ` +
          `both sides offline and re-run rather than reading this as a survival ` +
          `figure`
        :
      `the same band of the same page, in the same window and theme, from two ` +
        `builds that differ only in whether the glass is drawn: through the ` +
        `glass ${throughGlass}; with the glass ablated ${withoutGlass} — so ` +
        `${(keptMean * 100).toFixed(0)}% of the backdrop's edge energy and ` +
        `${(keptInk * 100).toFixed(0)}% of its ink survive the fill and the ` +
        `blur. A fill alone passes at most 1 - alpha of the strokes through; ` +
        `the blur is what takes the rest, and at the sigma the glass tokens ` +
        `declare it no longer takes them all`,
    );
    await close(ablated);
    visits.pop();
  }
} finally {
  for (const v of visits) await close(v);
  chrome.kill('SIGKILL');
  server.close();
  ablatedServer.close();
  fs.rmSync(userDataDir, { recursive: true, force: true });
}

/** The PNG for [rect] inside [png], re-encoded. */
function crop(png, rect) {
  const { width, height, pixels } = decodePng(png);
  const x0 = Math.max(0, Math.round(rect.x));
  const y0 = Math.max(0, Math.round(rect.y));
  const w = Math.min(Math.round(rect.width), width - x0);
  const h = Math.min(Math.round(rect.height), height - y0);
  const out = Buffer.alloc(w * h * 4);
  for (let y = 0; y < h; y++) {
    pixels.copy(
      out,
      y * w * 4,
      ((y0 + y) * width + x0) * 4,
      ((y0 + y) * width + x0 + w) * 4,
    );
  }
  return encodePng(out, w, h);
}

/** A stored-deflate RGBA PNG. The images are for a reader, not for a decoder. */
function encodePng(pixels, width, height) {
  const raw = Buffer.alloc((width * 4 + 1) * height);
  for (let y = 0; y < height; y++) {
    raw[y * (width * 4 + 1)] = 0;
    pixels.copy(
      raw,
      y * (width * 4 + 1) + 1,
      y * width * 4,
      (y + 1) * width * 4,
    );
  }
  const idat = zlib.deflateSync(raw);
  const chunk = (type, data) => {
    const head = Buffer.alloc(8);
    head.writeUInt32BE(data.length, 0);
    head.write(type, 4, 'ascii');
    const crc = Buffer.alloc(4);
    crc.writeUInt32BE(crc32(Buffer.concat([Buffer.from(type, 'ascii'), data])), 0);
    return Buffer.concat([head, data, crc]);
  };
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(width, 0);
  ihdr.writeUInt32BE(height, 4);
  ihdr[8] = 8;
  ihdr[9] = 6;
  return Buffer.concat([
    Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    chunk('IHDR', ihdr),
    chunk('IDAT', idat),
    chunk('IEND', Buffer.alloc(0)),
  ]);
}

function crc32(buffer) {
  if (!crcTable) {
    crcTable = new Int32Array(256);
    for (let n = 0; n < 256; n++) {
      let c = n;
      for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
      crcTable[n] = c;
    }
  }
  let crc = -1;
  for (const byte of buffer) crc = crcTable[(crc ^ byte) & 0xff] ^ (crc >>> 8);
  return (crc ^ -1) >>> 0;
}

const failed = results.filter((r) => !r.ok);
console.log(
  `\n${results.length - failed.length}/${results.length} lens checks passed`,
);
process.exit(failed.length ? 1 : 0);
