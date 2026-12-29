import fs from 'node:fs/promises';
import http from 'node:http';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import zlib from 'node:zlib';
import { promisify } from 'node:util';

const brotli = promisify(zlib.brotliCompress);
const dir = path.dirname(fileURLToPath(import.meta.url));
const publicDir = path.join(dir, 'public');
const port = Number(process.env.PORT || 5173);
const apiBaseUrl = (process.env.API_BASE_URL || process.env.FINTRACK_API_URL || '')
  .trim()
  .replace(/\/$/, '');

const MIME_TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.mjs': 'application/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
  '.ico': 'image/x-icon',
};

const COMPRESSIBLE = /^(?:text\/|application\/javascript|application\/json|image\/svg\+xml)/i;

const server = http.createServer(async (req, res) => {
  const method = req.method || 'GET';
  if (method !== 'GET' && method !== 'HEAD') {
    res.writeHead(405, { 'Content-Type': 'text/plain; charset=utf-8' });
    res.end('Method Not Allowed');
    return;
  }

  const reqUrl = new URL(req.url || '/', `http://${req.headers.host || 'localhost'}`);
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('X-Frame-Options', 'DENY');
  res.setHeader('Referrer-Policy', 'no-referrer');

  if (reqUrl.pathname === '/health') {
    res.writeHead(200, { 'Content-Type': 'application/json; charset=utf-8' });
    res.end(JSON.stringify({ status: 'ok', service: 'fintrack-admin' }));
    return;
  }

  if (reqUrl.pathname === '/config.js') {
    const body = `window.FINTRACK_CONFIG = Object.freeze({ apiBaseUrl: ${JSON.stringify(apiBaseUrl)} });\n`;
    res.writeHead(200, {
      'Content-Type': 'application/javascript; charset=utf-8',
      'Cache-Control': 'no-store',
    });
    res.end(body);
    return;
  }

  const requestedPath = reqUrl.pathname === '/' ? '/index.html' : reqUrl.pathname;
  const resolved = path.resolve(publicDir, `.${requestedPath}`);
  if (!resolved.startsWith(publicDir + path.sep) && resolved !== path.join(publicDir, 'index.html')) {
    res.writeHead(403, { 'Content-Type': 'text/plain; charset=utf-8' });
    res.end('Forbidden');
    return;
  }

  let filePath = resolved;
  let data;
  try {
    const stat = await fs.stat(filePath);
    if (stat.isDirectory()) {
      filePath = path.join(filePath, 'index.html');
    }
    data = await fs.readFile(filePath);
  } catch {
    try {
      filePath = path.join(publicDir, 'index.html');
      data = await fs.readFile(filePath);
    } catch {
      res.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' });
      res.end('Not Found');
      return;
    }
  }

  const ext = path.extname(filePath).toLowerCase();
  const contentType = MIME_TYPES[ext] || 'application/octet-stream';
  const acceptEncoding = String(req.headers['accept-encoding'] || '');
  const canBrotli = COMPRESSIBLE.test(contentType) && /\bbr\b/i.test(acceptEncoding) && data.byteLength >= 1024;

  if (canBrotli && method === 'GET') {
    const compressed = await brotli(data, { params: { [zlib.constants.BROTLI_PARAM_QUALITY]: 4 } });
    res.writeHead(200, {
      'Content-Type': contentType,
      'Content-Encoding': 'br',
      'Vary': 'Accept-Encoding',
      'Content-Length': String(compressed.byteLength),
      'Cache-Control': ext === '.html' ? 'no-cache' : 'public, max-age=300',
    });
    res.end(compressed);
    return;
  }

  res.writeHead(200, {
    'Content-Type': contentType,
    'Content-Length': String(data.byteLength),
    'Cache-Control': ext === '.html' ? 'no-cache' : 'public, max-age=300',
  });
  res.end(method === 'HEAD' ? undefined : data);
});

server.listen(port, '0.0.0.0', () => {
  console.info(`FinTrack Admin listening on http://localhost:${port}`);
});
