const http = require('http');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

const root = __dirname;
const publicDir = path.join(root, 'public');
const dataDir = path.join(root, 'data');
const dbFile = path.join(dataDir, 'cards.json');
fs.mkdirSync(dataDir, { recursive: true });

const seed = [
  { id:'AC-00028', type:'employee-serving', name:'Muhammad Akram', designation:'Proof Reader', cnic:'35202-2315649-2', organization:'Provincial Assembly of the Punjab', issueDate:'2025-10-09', expiryDate:'2027-09-27', status:'active', photo:'' },
  { id:'AC-00254', type:'press', name:'Zain Dilawaiz', designation:'Reporter', cnic:'31105-8479629-3', organization:'Press Times', issueDate:'2026-03-15', expiryDate:'2027-03-15', status:'active', photo:'' },
  { id:'AC-00316', type:'visitor', name:'Ayesha Khan', designation:'Visitor', cnic:'35202-5400416-1', organization:'Speaker’s Box', issueDate:'2026-08-12', expiryDate:'2026-08-12', status:'active', photo:'' }
];
if (!fs.existsSync(dbFile)) fs.writeFileSync(dbFile, JSON.stringify(seed, null, 2));
const read = () => JSON.parse(fs.readFileSync(dbFile, 'utf8'));
const write = cards => fs.writeFileSync(dbFile, JSON.stringify(cards, null, 2));
const json = (res, code, body) => { res.writeHead(code, {'Content-Type':'application/json'}); res.end(JSON.stringify(body)); };
const body = req => new Promise((resolve, reject) => { let data=''; req.on('data', c => data += c); req.on('end', () => { try { resolve(data ? JSON.parse(data) : {}); } catch(e) { reject(e); } }); });
const safeFile = (req, res) => {
  let file = req.url === '/' ? '/index.html' : decodeURIComponent(req.url.split('?')[0]);
  const full = path.normalize(path.join(publicDir, file));
  if (!full.startsWith(publicDir)) return json(res, 403, {error:'Forbidden'});
  fs.readFile(full, (err, data) => {
    if (err) return json(res, 404, {error:'Not found'});
    const ext = path.extname(full); const types={'.html':'text/html','.css':'text/css','.js':'application/javascript','.svg':'image/svg+xml'};
    res.writeHead(200, {'Content-Type':types[ext] || 'application/octet-stream'}); res.end(data);
  });
};
http.createServer(async (req, res) => {
  try {
    const url = new URL(req.url, 'http://localhost');
    if (url.pathname === '/api/cards' && req.method === 'GET') {
      let cards=read(), q=(url.searchParams.get('q')||'').toLowerCase(), type=url.searchParams.get('type')||'all';
      cards=cards.filter(c => (type==='all'||c.type===type) && (!q || Object.values(c).join(' ').toLowerCase().includes(q)));
      return json(res,200,cards);
    }
    if (url.pathname === '/api/stats' && req.method === 'GET') { const cards=read(); return json(res,200,{total:cards.length,active:cards.filter(c=>c.status==='active').length,expired:cards.filter(c=>c.status==='expired').length,types:[...new Set(cards.map(c=>c.type))].length}); }
    if (url.pathname.startsWith('/api/verify/') && req.method === 'GET') { const c=read().find(x=>x.id===decodeURIComponent(url.pathname.split('/').pop())); return c ? json(res,200,{valid:c.status==='active',card:c}) : json(res,404,{valid:false,message:'Card not found'}); }
    if (url.pathname === '/api/cards' && req.method === 'POST') { const item=await body(req); const cards=read(); item.id=item.id || `AC-${String(Date.now()).slice(-5)}`; if(cards.some(c=>c.id===item.id)) return json(res,409,{error:'Card number already exists'}); item.status=item.status||'active'; cards.unshift(item); write(cards); return json(res,201,item); }
    if (url.pathname.startsWith('/api/cards/') && req.method === 'PUT') { const id=decodeURIComponent(url.pathname.split('/').pop()), item=await body(req), cards=read(), ix=cards.findIndex(c=>c.id===id); if(ix<0)return json(res,404,{error:'Not found'}); cards[ix]={...cards[ix],...item,id}; write(cards); return json(res,200,cards[ix]); }
    if (url.pathname.startsWith('/api/cards/') && req.method === 'DELETE') { const id=decodeURIComponent(url.pathname.split('/').pop()), cards=read(), remaining=cards.filter(c=>c.id!==id); if(remaining.length===cards.length)return json(res,404,{error:'Not found'}); write(remaining); return json(res,200,{ok:true}); }
    safeFile(req,res);
  } catch(err) { json(res,400,{error:err.message||'Invalid request'}); }
}).listen(process.env.PORT || 3000, () => console.log('Assembly Card Studio running at http://localhost:3000'));
