const http = require('http');
const fs = require('fs');
const path = require('path');

const PORT = 80;
const PUBLIC_DIR = '/app/public';
const STATS_FILE = '/factorio-output/stream-stats.json';
const CATALOG_FILE = '/factorio-output/catalog.json';
const FACTORIO_LAYOUT_FILE = '/factorio-output/layout.json';
const LAYOUT_FILE = '/app/data/layout.json';

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.json': 'application/json; charset=utf-8'
};

function serveJson(res, filePath) {
  if (fs.existsSync(filePath)) {
    res.writeHead(200, {
      'Content-Type': 'application/json; charset=utf-8',
      'Cache-Control': 'no-store'
    });
    fs.createReadStream(filePath).pipe(res);
  } else {
    res.writeHead(404, { 'Content-Type': 'application/json' });
    res.end('{}');
  }
}

const server = http.createServer((req, res) => {
  const urlPath = req.url.split('?')[0];

  if (urlPath === '/api/layout') {
    if (req.method === 'GET') {
      if (fs.existsSync(LAYOUT_FILE)) {
        res.writeHead(200, {
          'Content-Type': 'application/json; charset=utf-8',
          'Cache-Control': 'no-store'
        });
        fs.createReadStream(LAYOUT_FILE).pipe(res);
      } else {
        res.writeHead(204);
        res.end();
      }
      return;
    }

    if (req.method === 'POST') {
      let body = '';
      req.on('data', chunk => { body += chunk; });
      req.on('end', () => {
        try {
          JSON.parse(body);
          fs.mkdirSync(path.dirname(LAYOUT_FILE), { recursive: true });
          fs.writeFileSync(LAYOUT_FILE, body, 'utf8');
          if (fs.existsSync('/factorio-output')) {
            fs.writeFileSync(FACTORIO_LAYOUT_FILE, body, 'utf8');
          }
          res.writeHead(200, { 'Content-Type': 'application/json' });
          res.end('{"ok":true}');
        } catch (e) {
          res.writeHead(400);
          res.end('{"error":"invalid json"}');
        }
      });
      return;
    }
  }

  if (urlPath === '/data/stream-stats.json') return serveJson(res, STATS_FILE);
  if (urlPath === '/data/catalog.json') return serveJson(res, CATALOG_FILE);

  const filePath = path.join(PUBLIC_DIR, urlPath === '/' ? 'index.html' : urlPath);
  if (filePath.startsWith(PUBLIC_DIR) && fs.existsSync(filePath) && fs.statSync(filePath).isFile()) {
    const ext = path.extname(filePath);
    res.writeHead(200, { 'Content-Type': MIME[ext] || 'application/octet-stream' });
    fs.createReadStream(filePath).pipe(res);
    return;
  }

  res.writeHead(404);
  res.end('Not found');
});

server.listen(PORT, () => {
  console.log(`Factorio HUD server running on port ${PORT}`);
});
