import https from 'node:https';
import { readFileSync, existsSync } from 'node:fs';
import { resolve, extname, join, sep } from 'node:path';
const root = resolve(process.env.BUILD_WEB_DIR || 'build/web-debug');
if (!existsSync(join(root, 'index.html'))) { throw new Error('Run flutter build web first.'); }
const certificateDirectory = join(process.env.LOCALAPPDATA, 'CafeDateFront', 'https');
const certificate = readFileSync(process.env.DEV_HTTPS_CERT || join(certificateDirectory, 'localhost.pem'));
const key = readFileSync(process.env.DEV_HTTPS_KEY || join(certificateDirectory, 'localhost.key'));
const api = new URL(process.env.API_TARGET || 'https://localhost:5443');
const types = {'.html':'text/html; charset=utf-8','.js':'application/javascript','.json':'application/json','.css':'text/css','.wasm':'application/wasm','.ttf':'font/ttf','.woff2':'font/woff2','.png':'image/png','.svg':'image/svg+xml','.bin':'application/octet-stream'};
https.createServer({cert:certificate,key},(request,response) => {
 const path = new URL(request.url, 'https://localhost').pathname;
 if (path.startsWith('/api/')) {
  const headers={...request.headers,host:api.host};
  const upstream=https.request(new URL(request.url,api),{method:request.method,headers,ca:certificate},(result) => {response.writeHead(result.statusCode,result.headers);result.pipe(response);});
  upstream.on('error',() => {response.writeHead(502,{'Content-Type':'application/problem+json'});response.end(JSON.stringify({title:'ارتباط با API برقرار نشد.'}));});
  request.pipe(upstream);return;
 }
 const file=resolve(root,'.'+decodeURIComponent(path==='/' ? '/index.html' : path));
 if (!file.startsWith(root+sep) || !existsSync(file)) {response.writeHead(404);response.end();return;}
 response.writeHead(200,{'Content-Type':types[extname(file)] || 'application/octet-stream','Cache-Control':'no-cache','X-Content-Type-Options':'nosniff'});response.end(readFileSync(file));
}).listen(4300,'0.0.0.0',() => console.log('CafeDate PWA: https://localhost:4300'));
