import http from 'node:http'
import {createReadStream,statSync} from 'node:fs'
const routes=new Map([
 ['/','index.html'],['/setup.html','setup.html'],['/site.css','site.css'],['/site.js','site.js'],['/book.png','book.png'],['/intake.png','intake.png'],['/Kuttu-Pustakam.apk','../Kuttu-Pustakam.apk'],['/mobile/README.md','../mobile/README.md']
])
const types={html:'text/html',css:'text/css',js:'text/javascript',png:'image/png',apk:'application/vnd.android.package-archive',md:'text/plain'}
const port=Number(process.env.LANDING_PORT||4180)
if(!Number.isInteger(port)||port<1024||port>65535)throw Error('Invalid port')
http.createServer((req,res)=>{
 const path=routes.get(req.url)
 if(!path||!['GET','HEAD'].includes(req.method)){res.writeHead(404);return res.end()}
 const file=new URL(path,import.meta.url)
 try{
  const type=path.split('.').pop()
  const size=statSync(file).size
  res.setHeader('X-Content-Type-Options','nosniff')
  res.setHeader('Content-Security-Policy',"default-src 'self'; frame-ancestors 'none'; object-src 'none'")
  if(type==='apk')res.setHeader('Content-Disposition','attachment; filename="Kuttu-Pustakam.apk"')
  res.writeHead(200,{'Content-Type':types[type]+(['md','html','css','js'].includes(type)?'; charset=utf-8':''),'Content-Length':size})
  if(req.method==='HEAD')return res.end()
  createReadStream(file).on('error',()=>res.destroy()).pipe(res)
 }catch{res.writeHead(404);res.end()}
}).listen(port,'127.0.0.1',()=>console.log('http://127.0.0.1:'+port))
