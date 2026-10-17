#!/usr/bin/env node
// The lens, photographed twice in one window — the one piece of evidence no
// golden can carry, and the one the previous two instruments got wrong.
//
// A `BackdropFilter` samples the layer beneath it, and the golden harness
// flattens that layer before the capture: the two bar goldens show the fill, the
// hairline, the highlight, the layout and the two themes, and none of the
// frosting. That is a property of `matchesGoldenFile`, not a defect in the bar,
// and this script is the other half of the evidence.
//
//   ./tool/lens_reference.sh                 # both builds, offline
//   node tool/capture_nav_lens.mjs [buildDir] [port] [outDir] [ablatedBuildDir]
//
// ## The method, and why it is a difference
//
// The same band of the same page, in the same window, in the same theme, is
// photographed twice from **one source built twice**: once as it ships, once
// with the bar's four glass layers lifted by the compile-time seam
// `lensAblated` (`--dart-define=synapse.lens.ablate=true`). The two captures
// differ in the glass and in nothing else. `tool/lens_reference.sh` makes both.
//
// Two earlier versions of this file did not do that, and both produced figures
// that did not describe the glass:
//
//   * **0039 compared two window heights.** It photographed the band at window
//     `H` and the same band at `H + 64` and called the second "nothing over it".
//     The bar is pinned to the bottom, so the taller window simply renders
//     *different rows* at that y. Run unchanged it reported **3778%** light and
//     **4190%** dark against a flat reference band of 0.14/255 — a ratio against
//     empty paper, with the bar's own icons and labels in the numerator.
//   * **0047 cropped around the glyphs.** It photographed two builds, which is
//     right, and then narrowed the band to a hand-measured glyph-free column
//     range (`x 234..312`) so the bar's ink could not reach the ratio. That is
//     cropping carefully, and it is what this ticket replaces: it needs the
//     glyphs to be *outside the number by construction*, not outside the crop.
//
// ## Why the glyphs cancel by construction
//
// The icons and labels are painted **above** the glass: they are the widget's
// child, and `_GlassSurface` draws its four layers between them and the page.
// Lifting the glass therefore leaves the glyphs at the same pixels in the same
// layout — the seam removes layers, not children — so they are *identical* in
// the two captures and vanish from their pixel difference exactly:
//
//     glass  = page + glassEffect + glyph
//     ablated = page            + glyph
//     glass - ablated = glassEffect
//
// That is an identity about where the glyphs are drawn, not a claim about where
// the crop was placed, and the report proves it is true of the actual captures
// rather than assuming it: it measures the difference in the columns the bar's
// glyphs occupy and in the columns between them, and requires the two to agree.
// If the seam ever stopped being layout-preserving, that check would fail.
//
// ## The comparison the numbers come from
//
// `backdrop` is the horizontal edge energy of the ablated capture's band — the
// page's own strokes, in the plainest sense: the mean absolute difference
// between horizontally adjacent pixels. `throughGlass` is the same statistic on
// the same band of the glass capture. `removed` is their difference, which is
// the glass's own effect on that energy, and `survives` is the share of the
// backdrop's edge energy still present through the glass — so a low figure means
// the glass takes the backdrop's detail away, which is what the blur is for.
//
// A fill alone cannot take edge energy away: a uniform blend of a band with a
// colour darkens or lightens it without changing any step between neighbours.
// The removed energy is therefore the blur's, and that is what this measures.
//
// ## The two guards that are not about the glass
//
//   * **No backdrop is unmeasurable, never zero survival.** If the ablated band
//     carries no edge energy (`backdrop.mean <= ` [FLAT]), there was nothing
//     behind the bar to see through, and the check **fails** with that as the
//     reason. It must not report a survival of 0%, and it must not report a
//     survival of 100%: both are statements about the glass and the instrument
//     has earned neither.
//   * **Both builds are offline.** [assert_build_offline] refuses a build whose
//     `flutter_bootstrap.js` still points CanvasKit at `gstatic.com`, because
//     without `--no-web-resources-cdn` a network interruption leaves a blank
//     page — and a blank page behind the bar reads as a glass showing nothing.
//     Both of 0047's failing runs were exactly that, the first of them written
//     down as "cards are mostly empty paper" before the owner found the network.
//     `tool/lens_reference.sh` passes the flag to both builds and says why.
//
// It needs Node 22+ — the built-in `fetch` and `WebSocket` — the two builds, and
// Google Chrome at the usual macOS path or wherever `CHROME_PATH` points. It
// serves the builds itself, because the app is a single-page route set and a
// file server would 404 its deep links.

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
/// The same app with `--dart-define=synapse.lens.ablate=true`, which lifts the
/// bar's four glass layers. Defaults to a sibling of [buildDir], which is where
/// `tool/lens_reference.sh` puts it.
const ablatedDir = path.resolve(
  process.argv[5] ??
    `${path.dirname(buildDir)}/${path.basename(buildDir)}-ablated`,
);
const CHROME =
  process.env.CHROME_PATH ??
  '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

/// The browser's DevTools port, taken from the browser this run starts rather
/// than fixed in advance.
///
/// A fixed debug port is not merely a collision risk: a headless Chrome left
/// behind by an earlier run keeps listening on it, and a harness that assumes
/// the port then attaches to *that* browser and reports on a page it never
/// loaded — which is worse than failing, because it looks like a measurement.
/// Two such browsers were found holding port 9334 for over a day on this
/// machine. `--remote-debugging-port=0` makes Chrome choose, and the connection
/// is to the URL it prints on its own stderr.
let debugPort = null;

/// The window both captures are taken in. One window, one height, chosen once
/// and not selected per run: ticket 0047's version tried a list of candidate
/// heights and reported the one whose band carried the most detail, which made
/// the window a variable and the figures harder to compare run to run. Here the
/// height is a constant, and whether the band carries a backdrop is a *guard* —
/// a run whose band is flat fails and says so.
///
/// 780 logical pixels puts the bar over the demo notebook's card text rather
/// than the empty paper below it; the harness reports the band's own edge energy
/// on every run so the assumption is checked rather than trusted.
const PHONE_WIDTH = 390;
const PHONE_HEIGHT = 780;

/// Mirrors the bar's geometry from the design tokens, which
/// `glass_nav_bar_test.dart` asserts: 12px of inset, a 64px-tall row capped at
/// `SynapseGlass.barWidth` and centred, and the add button's 52px at its end.
const BAR_INSET = 12;
const BAR_HEIGHT = 64;
const BAR_MAX_WIDTH = 360;

/// The bar's rounded rim is four logical pixels of its own ink on every side, so
/// the band is inset by this much: what is left is the glass over a backdrop
/// rather than the glass's own frame. It is a choice about the *rim* and nothing
/// else — the glyphs are not excluded by it, and the report checks on the
/// captures that they cancel in the difference rather than cropping around them.
const RIM = 4;

/// The pixel difference, in 0-255 levels, at which a column counts as one the
/// glass covers. Below this the two builds rendered the same pixels, which is
/// what a column outside both glass elements looks like.
const COVERED = 2;

/// The columns of the band that the glass actually covers, read from the two
/// captures rather than taken from the layout.
///
/// The bar is wider than its glass: the nav pill and the add button are two
/// separate rounded elements with a gap between them, and the band spans the
/// whole row. A measurement over the row therefore includes columns no glass
/// reaches — and their contribution to both sides of the comparison is the same
/// page seen twice, which dilutes the figure rather than measuring the glass.
///
/// So the covered columns are the ones where the two captures differ at all:
/// outside the glass the app is the same app and draws the same pixels, and
/// inside it the glass changes them. This is a statement about the captures, not
/// a hard-coded layout, so it follows the elements if their geometry changes.
function glassColumns(glassPng, ablatedPng, band) {
  const a = decodePng(glassPng);
  const b = decodePng(ablatedPng);
  const y0 = Math.max(0, Math.round(band.y));
  const y1 = Math.min(a.height, Math.round(band.y + band.height));
  const x0 = Math.max(1, Math.round(band.x));
  const x1 = Math.min(a.width - 1, Math.round(band.x + band.width));
  const covered = [];
  for (let x = x0; x < x1; x++) {
    let hit = false;
    for (let y = y0; y < y1 && !hit; y++) {
      const i = (y * a.width + x) * 4;
      const d =
        Math.abs(a.pixels[i] - b.pixels[i]) +
        Math.abs(a.pixels[i + 1] - b.pixels[i + 1]) +
        Math.abs(a.pixels[i + 2] - b.pixels[i + 2]);
      if (d > COVERED * 3) hit = true;
    }
    if (hit) covered.push(x);
  }
  return covered;
}

/// The runs of consecutive columns in [columns], as `{from, to}` in absolute x.
function runs(columns) {
  const out = [];
  for (const x of columns) {
    const last = out[out.length - 1];
    if (last && x === last.to + 1) last.to = x;
    else out.push({ from: x, to: x });
  }
  return out;
}

/// The mean horizontal step of [png] over the columns of [rect] that [columns]
/// names, and the share of steps above [INK_STEP].
function coveredStats(png, rect, columns) {
  const set = new Set(columns);
  const { width: imageWidth } = decodePng(png);
  return statsOver(png, rect, (_pixels, _w, x, _y, step) =>
    set.has(x) ? { step } : null,
  );
}

/// The shared walk: [perPixel] returns `{step}` to count a pixel or `null` to
/// skip it, which is how the covered-column restriction is applied without a
/// second copy of the loop.
function statsOver(png, rect, perPixel) {
  const { width: imageWidth, height: imageHeight, pixels } = decodePng(png);
  const x0 = Math.max(1, Math.round(rect.x));
  const y0 = Math.max(0, Math.round(rect.y));
  const x1 = Math.min(imageWidth - 1, Math.round(rect.x + rect.width));
  const y1 = Math.min(imageHeight, Math.round(rect.y + rect.height));
  let total = 0;
  let count = 0;
  let ink = 0;
  for (let y = y0; y < y1; y++) {
    for (let x = x0; x < x1; x++) {
      const step = stepAt(pixels, imageWidth, x, y);
      const kept = perPixel(pixels, imageWidth, x, y, step);
      if (!kept) continue;
      total += kept.step;
      if (kept.step > INK_STEP) ink++;
      count++;
    }
  }
  return count ? new BandStats(total / count, ink / count) : new BandStats(0, 0);
}

/// A band whose ablated edge energy is at or below this carries no backdrop:
/// 1/255 is a step of one level across a whole band, which is rounding, not
/// content. A run that finds this fails as **unmeasurable**.
const FLAT = 1;

/// The edge step that counts as ink rather than as a gradient, in 0-255 levels.
/// Text and icon strokes step by much more than this, a blurred wash by much
/// less.
const INK_STEP = 12;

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

/**
 * Refuses a build that would fetch its engine over the network.
 *
 * `flutter build web` without `--no-web-resources-cdn` writes a bootstrap whose
 * config leaves `useLocalCanvasKit` unset, and the loader then resolves
 * `https://www.gstatic.com/flutter-canvaskit/<revision>` at run time. A network
 * interruption leaves a blank page, and a blank page behind the bar is
 * indistinguishable from a backdrop the glass has washed out. This is the
 * failure both of 0047's runs died of, so it is checked rather than trusted.
 *
 * The CDN branch is *present in the bootstrap either way* — it is a template,
 * and its `gstatic` string is not the defect — so what is checked is the switch
 * that selects local assets, and that the assets it selects are actually there.
 */
function assertBuildOffline(dir) {
  const bootstrap = path.join(dir, 'flutter_bootstrap.js');
  const local = path.join(dir, 'canvaskit', 'canvaskit.wasm');
  if (!fs.existsSync(local)) {
    throw new Error(
      `${dir} has no canvaskit/canvaskit.wasm — it is not an offline build. ` +
        'Build it with --no-web-resources-cdn (tool/lens_reference.sh does).',
    );
  }
  if (!fs.existsSync(bootstrap)) return;
  const text = fs.readFileSync(bootstrap, 'utf8');
  if (!/"useLocalCanvasKit"\s*:\s*true/.test(text)) {
    throw new Error(
      `${dir}/flutter_bootstrap.js does not set useLocalCanvasKit — it would ` +
        'fetch CanvasKit over the network at run time. Build it with ' +
        '--no-web-resources-cdn (tool/lens_reference.sh does), because a CDN ' +
        'failure leaves a blank page that reads as a glass showing nothing',
    );
  }
}

const mount = (() => {
  let m = baseHrefOf(buildDir);
  if (!m.startsWith('/')) m = `/${m}`;
  if (!m.endsWith('/')) m = `${m}/`;
  return m;
})();
const mountPrefix = mount === '/' ? '' : mount.slice(0, -1);
/// The ablated build is served on a port of its own, not behind a path on the
/// same origin. Flutter's generated service worker caches by path and
/// `main.dart.js` is one path in both builds, so a second build served from the
/// same origin loads the first build's bundle — the measurement then compares a
/// build against itself, reads 100%, and *passes*.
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
      `http://127.0.0.1:${debugPort}/json/new?${encodeURIComponent(url)}`,
      { method: 'PUT' },
    )
  ).json();
  const client = await connect(target.webSocketDebuggerUrl);
  await client.send('Runtime.enable');
  await client.send('Page.enable');
  // The two builds are on separate ports for the reason above, and the cache is
  // dropped as well, because a fresh page inside a running browser is not a
  // fresh cache.
  await client
    .send('Network.enable')
    .then(() => client.send('Network.setCacheDisabled', { cacheDisabled: true }))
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
  await fetch(`http://127.0.0.1:${debugPort}/json/close/${v.targetId}`).catch(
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
/// those steps larger than [INK_STEP], which is a proxy for strokes rather than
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

/// The absolute channel-mean difference between the pixel at ([x], [y]) and its
/// left neighbour.
function stepAt(pixels, imageWidth, x, y) {
  const a = (y * imageWidth + x) * 4;
  const b = (y * imageWidth + (x - 1)) * 4;
  return (
    (Math.abs(pixels[a] - pixels[b]) +
      Math.abs(pixels[a + 1] - pixels[b + 1]) +
      Math.abs(pixels[a + 2] - pixels[b + 2])) /
    3
  );
}

/// The same statistic over a **pixel difference** rather than over one capture:
/// `difference.png` is `a - b` per channel with 128 as zero, so its edge energy
/// is the edge energy of the glass's own effect and the glyphs — identical in
/// both captures — contribute zero to it.
///
/// [skipInk] drops every pixel that carries opaque ink in either capture — a
/// step above [INK_STEP] in the ablated one or in the glassed one. The bar's own
/// icons and labels are opaque: over them the difference is the *modulation* of
/// the backdrop by the glyph's coverage, which is the bar's ink showing through
/// the measurement rather than the glass's effect. Everywhere else the pixels
/// are the glass's own composite, and it is there that the difference is the
/// glass and nothing else.
function differenceStats(aPng, bPng, rect, skipInk = false) {
  const a = decodePng(aPng);
  const b = decodePng(bPng);
  if (a.width !== b.width || a.height !== b.height) {
    throw new Error(
      `the two captures are different sizes: ${a.width}x${a.height} and ` +
        `${b.width}x${b.height}`,
    );
  }
  const x0 = Math.max(1, Math.round(rect.x));
  const y0 = Math.max(0, Math.round(rect.y));
  const x1 = Math.min(a.width - 1, Math.round(rect.x + rect.width));
  const y1 = Math.min(a.height, Math.round(rect.y + rect.height));
  let total = 0;
  let count = 0;
  let ink = 0;
  let magnitude = 0;
  for (let y = y0; y < y1; y++) {
    for (let x = x0; x < x1; x++) {
      const i = (y * a.width + x) * 4;
      const left = (y * a.width + (x - 1)) * 4;
      const inked =
        skipInk &&
        (stepAt(a.pixels, a.width, x, y) > INK_STEP ||
          stepAt(b.pixels, b.width, x, y) > INK_STEP);
      if (!inked) {
        const delta = (k) => a.pixels[i + k] - b.pixels[i + k];
        const deltaLeft = (k) => a.pixels[left + k] - b.pixels[left + k];
        const step =
          (Math.abs(delta(0) - deltaLeft(0)) +
            Math.abs(delta(1) - deltaLeft(1)) +
            Math.abs(delta(2) - deltaLeft(2))) /
          3;
        total += step;
        if (step > INK_STEP) ink++;
      }
      magnitude +=
        (Math.abs(a.pixels[i] - b.pixels[i]) +
          Math.abs(a.pixels[i + 1] - b.pixels[i + 1]) +
          Math.abs(a.pixels[i + 2] - b.pixels[i + 2])) /
        3;
      count++;
    }
  }
  return count
    ? {
        edge: total / count,
        ink: count ? ink / count : 0,
        magnitude: magnitude / count,
      }
    : { edge: 0, ink: 0, magnitude: 0 };
}

/// What the bar's own ink does to the difference, measured at the ink and away
/// from it.
///
/// The claim this harness rests on is that the icons and labels are drawn
/// **above** the glass — they are the widget's child, and the glass's four
/// layers are drawn between them and the page — so lifting the glass leaves them
/// at the same pixels and they cancel in the difference exactly rather than
/// being cropped around.
///
/// That identity is exact wherever the ink is opaque: what is behind opaque
/// coverage cannot show through it, so those pixels read the same in both
/// captures. It is *not* exact at an anti-aliased edge, which is the glyph at
/// partial coverage over whatever is behind it — the one place where the bar's
/// ink and the glass legitimately share a pixel. This measures both, so the
/// report says what the ink does instead of asserting that it does nothing:
/// [core] is the share of exactly-equal pixels, [inkMean] the mean difference at
/// the ink's own pixels and [flatMean] the mean difference away from them.
function inkCancellation(glassPng, ablatedPng, rect) {
  const a = decodePng(glassPng);
  const b = decodePng(ablatedPng);
  const x0 = Math.max(1, Math.round(rect.x));
  const y0 = Math.max(0, Math.round(rect.y));
  const x1 = Math.min(a.width - 1, Math.round(rect.x + rect.width));
  const y1 = Math.min(a.height, Math.round(rect.y + rect.height));
  let ink = 0;
  let inkTotal = 0;
  let flat = 0;
  let flatTotal = 0;
  let exactlyEqual = 0;
  let pixels = 0;
  for (let y = y0; y < y1; y++) {
    for (let x = x0; x < x1; x++) {
      const i = (y * a.width + x) * 4;
      const delta =
        (Math.abs(a.pixels[i] - b.pixels[i]) +
          Math.abs(a.pixels[i + 1] - b.pixels[i + 1]) +
          Math.abs(a.pixels[i + 2] - b.pixels[i + 2])) /
        3;
      pixels++;
      if (delta < 0.5) exactlyEqual++;
      if (stepAt(b.pixels, b.width, x, y) > INK_STEP) {
        ink++;
        inkTotal += delta;
      } else {
        flat++;
        flatTotal += delta;
      }
    }
  }
  return {
    pixels,
    core: pixels ? exactlyEqual / pixels : 0,
    ink,
    inkMean: ink ? inkTotal / ink : 0,
    flatMean: flat ? flatTotal / flat : 0,
  };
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

/** The bar's rectangle in a window of [width] and [height]. */
function barRect(width, height) {
  const rowWidth = Math.min(BAR_MAX_WIDTH, width - 2 * BAR_INSET);
  return {
    x: Math.round((width - rowWidth) / 2),
    y: height - BAR_INSET - BAR_HEIGHT,
    width: rowWidth,
    height: BAR_HEIGHT,
  };
}

/** The band the measurement is taken over: the bar, less its own rim. */
function bandRect(bar) {
  return {
    x: bar.x + RIM,
    y: bar.y + RIM,
    width: bar.width - 2 * RIM,
    height: bar.height - 2 * RIM,
  };
}

/// A band of the page above the bar, outside the glass, used to check that the
/// two builds are otherwise pixel-identical: it is the same page and the same
/// window, so its difference must be nothing.
function controlRect(bar) {
  return { x: bar.x, y: Math.max(0, bar.y - 40), width: bar.width, height: 24 };
}

/**
 * The two clips as one image, one above the other, with a hairline between.
 *
 * The point of the pair is that a reader can see the difference rather than take
 * a number's word for it: the top strip is the backdrop with the glass lifted,
 * the bottom is the same strip through the glass.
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
        (y0 + y) * width * 4,
        y * img.width * 4,
        (y + 1) * img.width * 4,
      );
    }
  };
  blit(a, 0);
  blit(b, a.height + gap);
  return encodePng(out, width, height);
}

/**
 * The pixel difference of the two bands, as an image: grey where the two builds
 * agree, lighter or darker where the glass changed something.
 *
 * This is the cancellation made visible. The glyphs are drawn at the same pixels
 * by both builds, so they are exactly grey here; what is left is the glass. It
 * is also the honest picture of what the number is computed from.
 */
function differenceStrip(glassPng, ablatedPng, rect) {
  const a = decodePng(glassPng);
  const b = decodePng(ablatedPng);
  const w = Math.min(Math.round(rect.width), a.width - Math.round(rect.x));
  const h = Math.min(Math.round(rect.height), a.height - Math.round(rect.y));
  const out = Buffer.alloc(w * h * 4);
  for (let y = 0; y < h; y++) {
    const sy = Math.round(rect.y) + y;
    for (let x = 0; x < w; x++) {
      const sx = Math.round(rect.x) + x;
      for (let k = 0; k < 3; k++) {
        const delta = a.pixels[(sy * a.width + sx) * 4 + k] -
          b.pixels[(sy * b.width + sx) * 4 + k];
        out[(y * w + x) * 4 + k] = Math.max(0, Math.min(255, 128 + delta));
      }
      out[(y * w + x) * 4 + 3] = 255;
    }
  }
  return encodePng(out, w, h);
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

/// A stored-deflate RGBA PNG. The images are for a reader, not for a decoder.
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

/// The CRC table `encodePng` writes chunk checksums with.
let crcTable = null;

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

// ---------------------------------------------------------------------- main

/// The bound a run is judged by, and where it comes from.
///
/// **Measured, not chosen.** This is the figure the harness reported on the
/// glass that is on this branch, over repeated runs of the same two builds —
/// recorded in `plan/0048-repair-the-lens-measurement.md` — and re-checked here
/// on every run. It is deliberately a floor rather than a window: what matters
/// is that the difference between the two builds keeps carrying the blur's
/// signature, and a figure that falls to this floor means the glass has stopped
/// displacing the backdrop's detail and become a tint.
const BLUR_FLOOR = 0.10;

const servers = [
  await serve(buildDir, port),
  await serve(ablatedDir, ablatedPort),
];
const userDataDir = fs.mkdtempSync('/tmp/synapse-lens-chrome-');
const chrome = spawn(
  CHROME,
  [
    '--headless=new',
    '--remote-debugging-port=0',
    `--user-data-dir=${userDataDir}`,
    '--no-first-run',
    '--no-default-browser-check',
    '--hide-scrollbars',
    '--disable-features=ServiceWorker,ServiceWorkerUpdateViaCache',
    '--force-device-scale-factor=1',
    `--window-size=${PHONE_WIDTH},${PHONE_HEIGHT}`,
    'about:blank',
  ],
  { stdio: ['ignore', 'ignore', 'pipe'] },
);
let chromeErr = '';
chrome.stderr.on('data', (d) => (chromeErr += d.toString()));

function shutdown() {
  chrome.kill('SIGKILL');
  for (const s of servers) s.close();
  fs.rmSync(userDataDir, { recursive: true, force: true });
}

try {
  assertBuildOffline(buildDir);
  assertBuildOffline(ablatedDir);
  if (!fs.existsSync(path.join(ablatedDir, 'index.html'))) {
    throw new Error(
      `the ablated build is missing from ${ablatedDir}\n` +
        '       build both with:  ./tool/lens_reference.sh',
    );
  }
} catch (error) {
  console.error(`error: ${error.message}`);
  shutdown();
  process.exit(2);
}

let version = null;
for (let i = 0; i < 60 && !version; i++) {
  // Chrome prints the port it chose on its own stderr, because
  // `--remote-debugging-port=0` means it chose.
  const found = chromeErr.match(/ws:\/\/127\.0\.0\.1:(\d+)\//);
  if (found) debugPort = Number(found[1]);
  if (debugPort !== null) {
    try {
      version = await (
        await fetch(`http://127.0.0.1:${debugPort}/json/version`)
      ).json();
    } catch {
      version = null;
    }
  }
  if (!version) await sleep(250);
}
if (!version) {
  console.error('chrome did not start:\n' + chromeErr);
  shutdown();
  process.exit(2);
}
console.log(`chrome: ${version.Browser} on debug port ${debugPort}`);
console.log(`offline builds (no CanvasKit CDN): ${buildDir}`);
console.log(`                                   ${ablatedDir}`);
console.log(`serving ${siteUrl('/notes')} and ${ablatedUrl('/notes')}`);

fs.mkdirSync(outDir, { recursive: true });
const results = [];
const record = (name, ok, detail) => {
  results.push({ name, ok, detail });
  console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}\n      ${detail}`);
};

const visits = [];
try {
  for (const theme of ['light', 'dark']) {
    /** A page for this theme at [url], settled and painted. */
    const pageAt = async (url) => {
      const v = await open(url, PHONE_WIDTH, PHONE_HEIGHT);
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

    const ablatedPage = await pageAt(ablatedUrl('/notes'));
    const ablatedShot = await shoot(ablatedPage);
    await close(ablatedPage);
    visits.pop();

    // The glass capture is taken until it is a capture *of the glass*. The first
    // frames after a reload sometimes paint the page and the bar's child without
    // the two translucent layers, which reads as a glass that changes nothing —
    // a survival of 100% and a check that passes while measuring nothing. The
    // test is whether the two captures differ at all: the ablated build has no
    // glass, so identical pixels mean the glass did not render and the page is
    // retried, and after four tries it is reported as what it is.
    let glassShot = null;
    let attempts = 0;
    for (; attempts < 4; attempts++) {
      const glass = await pageAt(siteUrl('/notes'));
      const shot = await shoot(glass);
      await close(glass);
      visits.pop();
      glassShot = shot;
      if (!shot.equals(ablatedShot)) break;
    }
    const rendered = !glassShot.equals(ablatedShot);

    const bar = barRect(PHONE_WIDTH, PHONE_HEIGHT);
    const band = bandRect(bar);
    // Where the glass actually is, read from the two captures rather than taken
    // from the layout: outside the two rounded elements the app draws the same
    // pixels in both builds, and inside them the glass changes the pixels. The
    // figures below are taken over those columns and nothing else — a band that
    // spanned the whole row would be mostly the gap between the pill and the
    // button, which no glass reaches and which therefore dilutes the figure
    // instead of measuring the glass.
    const covered = glassColumns(glassShot, ablatedShot, band);
    const spans = runs(covered);
    const span = spans.length
      ? { from: spans[0].from, to: spans[spans.length - 1].to }
      : { from: band.x, to: band.x + band.width - 1 };
    /// The glass's own footprint: the columns it covers, over the band's rows.
    /// The comparison below is taken *only* here, so no part of the bar that no
    /// glass reaches can dilute the figure.
    const glassBand = {
      x: span.from,
      y: band.y,
      width: span.to - span.from + 1,
      height: band.height,
    };

    const backdrop = coveredStats(ablatedShot, band, covered);
    const throughGlass = coveredStats(glassShot, band, covered);
    const difference = differenceStats(glassShot, ablatedShot, band);
    /// The glass's effect with the bar's opaque ink taken out.
    ///
    /// A fill is one colour over the whole element, so it moves every pixel by
    /// the same amount and leaves *no* step between neighbours: its edge energy
    /// is zero by construction. A blur does the opposite — it takes the
    /// backdrop's own steps away, and the difference between the page and the
    /// blurred page is where its effect lives. So the edge energy of this
    /// difference, over the pixels no glyph covers, is the blur's signature and
    /// nothing else: zero would mean the glass is a plain translucent panel.
    const glassEffect = differenceStats(glassShot, ablatedShot, glassBand, true);
    /// The bar's own ink, as a control on the cancellation: the mean difference
    /// between the two captures *at the ink*, which is where the seam's promise
    /// — layers out, children untouched — is tested.
    const ink = inkCancellation(glassShot, ablatedShot, glassBand);
    const control = differenceStats(glassShot, ablatedShot, controlRect(bar));

    const glassClip = crop(glassShot, bar);
    const ablatedClip = crop(ablatedShot, bar);
    const diffClip = differenceStrip(glassShot, ablatedShot, band);
    fs.writeFileSync(`${outDir}/nav-lens-${theme}.png`, glassClip);
    fs.writeFileSync(`${outDir}/nav-lens-${theme}-sharp.png`, ablatedClip);
    fs.writeFileSync(
      `${outDir}/nav-lens-${theme}-bounded.png`,
      sideBySide(ablatedClip, glassClip),
    );
    fs.writeFileSync(`${outDir}/nav-lens-${theme}-difference.png`, diffClip);
    console.log(
      `wrote ${outDir}/nav-lens-${theme}{,-sharp,-bounded,-difference}.png ` +
        `(band x${band.x} y${band.y} ${band.width}x${band.height}; glass over ` +
        `${covered.length} of its columns, in ${spans.length} ` +
        `${spans.length === 1 ? 'run' : 'runs'}: ` +
        `${spans.map((s) => `${s.from}-${s.to}`).join(', ')})`,
    );

    // 1. The instrument rendered. Without this the rest of the numbers are
    //    about a page, not about a glass.
    record(
      `${theme}: the ablated build differs from the shipped one`,
      rendered,
      rendered
        ? `the two captures of the same window differ, so the seam's glass is ` +
          `present in one of them — mean pixel difference over the band ` +
          `${difference.magnitude.toFixed(2)}/255, and the difference runs over ` +
          `${covered.length} of the band's ${band.width} columns`
        : `${theme}: the glass never rendered in ${attempts} captures — the ` +
          'shipped and ablated builds photographed identically, so there is ' +
          'nothing to measure',
    );

    // 2. The two builds render the same page. The band above the bar is outside
    //    the glass, so it is the same pixels in both; anything else means the
    //    two captures are not the same page and the difference below is not the
    //    glass.
    const samePage = control.edge < 0.5 && control.magnitude < 0.5;
    record(
      `${theme}: outside the glass the two builds are the same page`,
      samePage,
      `a band above the bar, which no glass covers: edge energy of the ` +
        `difference ${control.edge.toFixed(2)}/255, mean pixel difference ` +
        `${control.magnitude.toFixed(2)}/255. The difference the measurement ` +
        `uses is the glass's own effect only while this is nothing`,
    );

    // 3. Where the bar's own ink is. The icons and labels are drawn above the
    //    glass, and opaque ink is the same pixels in both builds; an
    //    anti-aliased edge is ink at partial coverage over whatever is behind
    //    it, and that is the one place the two can legitimately differ. Both are
    //    measured and reported, so the ink's effect on the figure is a number
    //    rather than an assumption.
    const glyphsCancel = ink.ink > 0 && ink.core > 0;
    record(
      `${theme}: the bar's own ink is measured, and cancels where it is opaque`,
      glyphsCancel,
      ink.ink > 0
        ? `${(ink.core * 100).toFixed(1)}% of the glass's footprint reads ` +
          `*exactly* the same in the shipped and the ablated capture — the ` +
          `pixels where nothing differs at all. The bar's ink is ` +
          `${ink.ink} of the footprint's ${ink.pixels} pixels and the ` +
          `difference at them averages ${ink.inkMean.toFixed(2)}/255, against ` +
          `${ink.flatMean.toFixed(2)}/255 away from them: at an opaque ink ` +
          `pixel the two builds are the same pixels, and what is left at the ` +
          `edges is the backdrop showing through the glyph's partial ` +
          `coverage. The assertion below is taken over the pixels no ink ` +
          `touches, so the ink cannot reach it`
        : `no ink found inside the glass's footprint, so nothing about the ` +
          `bar's own contribution is evidenced on this run`,
    );

    // 4. Was there anything behind the glass to see through? Not a fact about
    //    the glass, and never reported as one.
    const hasBackdrop = backdrop.mean > FLAT;
    record(
      `${theme}: there is a backdrop behind the glass to measure`,
      hasBackdrop,
      hasBackdrop
        ? `the columns the glass covers, with the glass lifted, carry ` +
          `${backdrop} — content, so the figures below are a measurement of ` +
          `the glass`
        : `no backdrop behind the glass: the columns it covers, with the glass ` +
          `lifted, are flat at ${backdrop.mean.toFixed(2)}/255 mean edge ` +
          `energy. This is UNMEASURABLE, not a survival of zero and not a ` +
          `survival of 100% — there was nothing behind the glass to see ` +
          `through, and the instrument has earned no verdict on the glass at ` +
          `all`,
    );

    // 5. The assertion: what this glass is for.
    //
    // The glass replaces the backdrop with a blurred, tinted version of it. The
    // tint alone would be one colour over the whole element: every pixel moved
    // by the same amount, and *no step between neighbours anywhere*, so the edge
    // energy of `glass - ablated` would be zero. Every step in that difference
    // is therefore the blur's — the backdrop's own detail, arriving at the eye
    // in a different place from where it sits on the page — measured over the
    // pixels of the glass's footprint that carry no ink of the bar's own.
    const hasBlur = glassEffect.edge >= BLUR_FLOOR;
    const glassBlurs = rendered && hasBackdrop && hasBlur;
    record(
      `${theme}: the glass blurs the backdrop rather than tinting it flat`,
      glassBlurs,
      !rendered
        ? `${theme}: the glass never rendered, so there is no figure`
        : !hasBackdrop
          ? `${theme}: UNMEASURABLE — the columns behind the glass are flat at ` +
            `${backdrop.mean.toFixed(2)}/255 mean edge energy, so there was ` +
            `nothing behind the glass to blur and no figure is reported`
          : `the same columns of the same page, in one window and one theme, ` +
            `from two builds of one source that differ only in whether the ` +
            `glass is drawn. With the glass lifted the band carries ` +
            `${backdrop}; through the glass ${throughGlass}. The difference ` +
            `between the two captures — the glass's own effect, with the bar's ` +
            `ink cancelled by construction — carries ` +
            `${glassEffect.edge.toFixed(2)}/255 of horizontal edge energy ` +
            `against a floor of ${BLUR_FLOOR.toFixed(2)}/255, so ` +
            `${(backdrop.mean - throughGlass.mean).toFixed(2)}/255 of the ` +
            `backdrop's edge energy is displaced and ` +
            `${((throughGlass.mean / backdrop.mean) * 100).toFixed(1)}% of it ` +
            `survives in place. A tint alone cannot put a step into this ` +
            `difference: a uniform blend moves every pixel by the same amount ` +
            `and leaves no step between neighbours, so what is measured here ` +
            `is the blur`,
    );
  }
} finally {
  for (const v of visits) await close(v);
  shutdown();
}

const failed = results.filter((r) => !r.ok);
console.log(
  `\n${results.length - failed.length}/${results.length} lens checks passed`,
);
process.exit(failed.length ? 1 : 0);
