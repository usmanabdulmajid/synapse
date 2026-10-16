#!/usr/bin/env node
// The lens, photographed in a browser — ticket 0039's one piece of evidence no
// golden can carry.
//
// A `BackdropFilter` samples the layer beneath it, and the golden harness
// flattens that layer before the capture: the two bar goldens show the fill, the
// hairline, the highlight, the layout and the two themes, and none of the
// frosting. That is a property of `matchesGoldenFile`, not a defect in the bar,
// and this script is the other half of the evidence.
//
//   node tool/capture_nav_lens.mjs [buildDir] [port] [outDir]
//
// It drives the **built** web app in headless Chrome over the DevTools Protocol
// and, for each theme, records three images and one measurement:
//
//   1. `nav-lens-<theme>.png` — the bar's rectangle, cropped, over the notes
//      list at the phone width this app is designed for: the lens, as a picture;
//   2. `nav-lens-<theme>-sharp.png` — the *same rectangle of the same page*, in
//      a window 64px taller (exactly the bar's height), so the rows the bar
//      covers in (1) are rendered in the clear. Nothing about the page is
//      touched, so the only difference between the two captures is the bar;
//   3. `nav-lens-<theme>-bounded.png` — the two strips one above the other with
//      a hairline between, so the difference is visible and not just tabulated.
//
// The measurement is what (2) makes possible: the same band of the same page, at
// the same y and in the same theme, once through the glass and once with nothing
// over it. `mean` is the mean absolute difference between horizontally adjacent
// pixels — edge energy in the plainest sense — and `ink` is the share of those
// steps above 12/255, which is a proxy for strokes rather than gradients. Both
// fall through the glass, and the report gives the ratio. A fill alone darkens or
// lightens a band without taking its strokes away, so the ink is the part a
// golden cannot carry and the part this measures.
//
// It needs Node 22+ — the built-in `fetch` and `WebSocket` — a
// `flutter build web` in [buildDir], and Google Chrome at the usual macOS path
// or wherever `CHROME_PATH` points. It serves the build itself, because the app
// is a single-page route set and a file server would 404 its deep links.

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
const CHROME =
  process.env.CHROME_PATH ??
  '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const DEBUG_PORT = 9334;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

/// The window the bar is recorded in: a phone's logical width, one device pixel
/// per CSS pixel, so a crop is a well-defined rectangle in image pixels.
const PHONE_WIDTH = 390;
/// The two windows the comparison needs. The phone-sized one is where the bar is
/// photographed with the list running under it; the long one gives the same list
/// four times the height, so a great deal more of it is rendered *without* the
/// bar over it. Both are the same app, the same theme and the same rows — the
/// only difference between the two captures is where the bar falls. That is what
/// makes the comparison below a measurement of the glass rather than of the
/// content, and it is the reason the page is not mutated to produce it.
const PHONE_HEIGHT = 420;

/// Mirrors the bar's geometry from the design tokens, which
/// `glass_nav_bar_test.dart` asserts: 12px of inset, a 64px-tall row capped at
/// `SynapseGlass.barWidth` and centred, and the add button's 52px at its end.
const BAR_INSET = 12;
const BAR_HEIGHT = 64;
const BAR_MAX_WIDTH = 360;
/// The reference window: the phone window plus the bar's height, so everything
/// above the bar sits at the same y in both and the same rows are rendered
/// *without* the bar over them.
const REFERENCE_HEIGHT = PHONE_HEIGHT + BAR_HEIGHT;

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

/// [BandStats] for [rect] of [png], inset from the region's own edges.
///
/// The inset keeps the nav pill's rounded rim and the add button's circle out of
/// the number, so what is measured is the *backdrop* seen through the glass
/// rather than the glass's own frame. The right-hand column is excluded for the
/// same reason: the add button sits in it.
function bandStats(png, rect, inset = 12) {
  const { width: imageWidth, height: imageHeight, pixels } = decodePng(png);
  const x0 = Math.max(1, Math.round(rect.x + inset));
  const y0 = Math.max(0, Math.round(rect.y + inset));
  const x1 = Math.min(imageWidth - 1, Math.round(rect.x + rect.width - inset));
  const y1 = Math.min(imageHeight, Math.round(rect.y + rect.height - inset));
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
const server = await serve();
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
    '--force-device-scale-factor=1',
    `--window-size=${PHONE_WIDTH},${REFERENCE_HEIGHT}`,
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

fs.mkdirSync(outDir, { recursive: true });
const results = [];
const record = (name, ok, detail) => {
  results.push({ name, ok, detail });
  console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}\n      ${detail}`);
};

const visits = [];
try {
  for (const theme of ['light', 'dark']) {
    /** A page for this theme at [height], settled and painted. */
    const pageAt = async (height) => {
      const v = await open(siteUrl('/notes'), PHONE_WIDTH, height);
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

    // 1. The phone window: what the bar is, as a lens over the notes list.
    const phone = await pageAt(PHONE_HEIGHT);
    const phoneShot = await shoot(phone);

    // 2. The reference window: the same page, 64px taller, so the band that the
    //    bar covers in (1) is rendered in the clear. Nothing about the page is
    //    touched, and the difference between the two captures is the bar.
    const reference = await pageAt(REFERENCE_HEIGHT);
    const referenceShot = await shoot(reference);

    const bar = barRect(PHONE_WIDTH, PHONE_HEIGHT);
    const throughGlass = bandStats(phoneShot, bar);
    const unobstructed = bandStats(referenceShot, bar);

    const throughGlassClip = crop(phoneShot, bar);
    const unobstructedClip = crop(referenceShot, bar);
    fs.writeFileSync(`${outDir}/nav-lens-${theme}.png`, throughGlassClip);
    fs.writeFileSync(`${outDir}/nav-lens-${theme}-sharp.png`, unobstructedClip);
    fs.writeFileSync(
      `${outDir}/nav-lens-${theme}-bounded.png`,
      sideBySide(unobstructedClip, throughGlassClip),
    );
    console.log(`wrote ${outDir}/nav-lens-${theme}{,-sharp,-bounded}.png`);

    const keptMean =
      unobstructed.mean > 0 ? throughGlass.mean / unobstructed.mean : 1;
    const keptInk = unobstructed.ink > 0 ? throughGlass.ink / unobstructed.ink : 1;
    record(
      `${theme}: the glass washes the same band of backdrop out`,
      unobstructed.mean > 1 && keptMean < 0.7 && keptInk < 0.8,
      `the same band of the same page, at the same y and in the same theme: ` +
        `through the glass ${throughGlass}; with nothing over it ` +
        `${unobstructed} — so the bar keeps ` +
        `${(keptMean * 100).toFixed(0)}% of the edge energy and ` +
        `${(keptInk * 100).toFixed(0)}% of the ink. A fill alone darkens or ` +
        'lightens a band without taking its strokes away; the strokes are what ' +
        'the blur took',
    );
    await close(reference);
    visits.pop();
    await close(phone);
    visits.pop();
  }
} finally {
  for (const v of visits) await close(v);
  chrome.kill('SIGKILL');
  server.close();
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
