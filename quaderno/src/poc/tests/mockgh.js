// throwaway mock of the 5 GitHub REST calls the client-only editor makes
const http = require('http'), fs = require('fs'), path = require('path');
const files = {'deploy.md': fs.readFileSync(process.argv[2] + '/deploy.md', 'utf8')};
const log = [];
http.createServer((req, res) => {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Headers', 'Authorization, Accept, Content-Type');
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, PUT');
  if (req.method === 'OPTIONS') return res.end();
  let body = ''; req.on('data', d => body += d); req.on('end', () => {
    const u = req.url; log.push(req.method + ' ' + u.split('?')[0] + ' auth=' + (req.headers.authorization||'').slice(0,12));
    const j = x => res.end(JSON.stringify(x));
    if (u === '/_log') return j({log, files});
    let m;
    if (req.method === 'GET' && (m = u.match(/contents\/(.*)\?ref=/))) return j({sha: 'sha0', content: Buffer.from(files[m[1]]).toString('base64')});
    if (u.endsWith('/git/ref/heads/main')) return j({object: {sha: 'c0ffee'}});
    if (req.method === 'POST' && u.endsWith('/git/refs')) return j({ref: JSON.parse(body).ref});
    if (req.method === 'PUT' && (m = u.match(/contents\/(.*)$/))) { const b = JSON.parse(body); files[m[1] + '@' + b.branch] = Buffer.from(b.content, 'base64').toString('utf8'); return j({content: {sha: 'sha1'}}); }
    if (req.method === 'POST' && u.endsWith('/pulls')) return j({number: 7, html_url: 'https://github.com/o/r/pull/7'});
    res.statusCode = 404; j({message: 'nope'});
  });
}).listen(8098);
// static site on another origin
http.createServer((req, res) => {
  const f = path.join('/tmp/site', decodeURIComponent(req.url.split('?')[0]) === '/' ? 'index.html' : decodeURIComponent(req.url.split('?')[0]));
  fs.readFile(f, (e, d) => { if (e) { res.statusCode = 404; return res.end(); } res.setHeader('Content-Type', f.endsWith('.js') ? 'text/javascript' : 'text/html; charset=utf-8'); res.end(d); });
}).listen(8097);
