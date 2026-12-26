import {test} from 'node:test'
import assert from 'node:assert/strict'
import {assist,server} from './server.mjs'
const input={note:'Sample',file:'YQ==',mime:'image/png'}
test('mobile extraction ignores fields missing in the source and flags uncertainty',async()=>{
 const content=JSON.stringify({name:'Anushia',location:'Invented location',total:'600',tag:'[?]',warning:'check tag'})
 const output=await assist('draft',{note:'Anushia price 600 tag [?]'},'mock',
  mock(['v1/chat/completions',{choices:[{message:{content}}]}]))
 assert.deepEqual(JSON.parse(output),{fields:{name:'Anushia',total:'600'},warning:'check tag',rejected:true})
 await assert.rejects(assist('draft',input,'mock',mock(['v1/chat/completions',{choices:[{message:{content:'bad response'}}]}])))
})
test('spoken mobile reply uses Telugu',async()=>{
 const audio=await assist('speak',{note:'గులాబీ కవర్',language:'te-IN'},'mock',async(url,opts)=>{
  const body=JSON.parse(opts.body)
  assert.equal(body.target_language_code,'te-IN')
  assert.equal(body.model,'bulbul:v3')
  return Response.json({audios:['audio']})
 })
 assert.equal(audio,'audio')
})
function mock(...steps){
 return async(url,opts)=>{
  const [suffix,result]=steps.shift()
  assert.ok(url.endsWith(suffix))
  assert.ok(opts.headers['api-subscription-key'])
  return Response.json(result)
 }
}
test('photo polls and rejects partial results',async()=>{
 const run=status=>assist('photo',input,'mock',mock(['extract',{job_id:'j'}],['j/status',{status}],['j/results',{result:{note:'sample'}}]),async()=>{})
 assert.equal(await run('completed'),'sample')
 await assert.rejects(run('partially_completed'),/Incomplete/)
})
test('speech, translation, reconciliation, reading',async()=>{
 for(const [name,path,result] of [
 ['voice','speech-to-text',{transcript:'ok'}],['translate','translate',{translated_text:'ok'}],
 ['structure','v1/chat/completions',{choices:[{message:{content:'ok'}}]}],
 ['speak','text-to-speech',{audios:['ok']}]
 ])assert.equal(await assist(name,{...input,mime:'audio/wav'},'mock',mock([path,result])),'ok')
})
test('fail closed on rate limit, empty output and invalid file',async()=>{
 await assert.rejects(assist('translate',input,'mock',async()=>new Response('',{status:429})),/429/)
 await assert.rejects(assist('translate',input,'mock',mock(['translate',{}])),/Empty/)
 await assert.rejects(assist('voice',input,'mock'),/Invalid/)
})
test('no key and cross-origin access',async t=>{
 const s=server('')
 await new Promise(resolve=>s.listen(0,'127.0.0.1',resolve))
 t.after(()=>s.close())
 for(const [origin,status] of [['http://127.0.0.1:4173',503],['https://example.org',403]]){
  const r=await new Promise((resolve,reject)=>import('node:http').then(({request})=>request({hostname:'127.0.0.1',port:s.address().port,method:'POST',path:'/voice',headers:{host:'127.0.0.1:4173',origin,'content-type':'application/json'}},res=>{res.resume();resolve(res.statusCode)}).on('error',reject).end()))
  assert.equal(r,status)
 }
})
