const $=s=>document.querySelector(s)
const el=(tag,value='',cls='')=>{const n=document.createElement(tag);n.textContent=value;n.className=cls;return n}
const statuses=['Received','Cutting','Stitching','Ready','Collected']
const schema={customer:'Customer',contact:'Contact',garment:'Garment',tag:'Handwritten bag tag',measurements:'Measurements',units:'Units',due:'Due date',status:'Status',location:'Bag location · enter manually'}
const inputs={}
for(const [key,title] of Object.entries(schema)){
 const label=el('label',title)
 const options=key==='status'?statuses:key==='units'?['in','cm','Mixed (mark each)']:null
 const n=inputs[key]=el(options?'select':key==='measurements'?'textarea':'input')
 if(options)for(const v of ['',...options])n.add(new Option(v||'Unknown',v))
 if(key==='due')n.type='date'
 n.name=key;n.maxLength=key==='measurements'?500:100
 n.placeholder=({location:'Room, rack, shelf or bin',measurements:'Chest 38, sleeve 22…'})[key]||''
 label.append(n);$('#fields').append(label)
}
const day=d=>[d.getFullYear(),String(d.getMonth()+1).padStart(2,'0'),String(d.getDate()).padStart(2,'0')].join('-')
const seed=[
 ['Meera Rao','Blouse','A-12','Rack A · Shelf 2','Stitching'],
 ['Arjun Das','Kurta','B-07','Blue bin · Window','Ready'],
 ['Nisha Jain','Salwar suit','C-03','Rack C · Shelf 1','Cutting'],
 ['Meera Sen','Trouser','A-12','Back room · Box 4','Received'],
 ['Dev Shah','Shirt','B-11','Rack B · Shelf 3','Stitching'],
 ['Tara Roy','Lehenga','D-02','','Collected']
].map(([customer,garment,tag,location,status],i)=>{
 const d=new Date();d.setDate(d.getDate()+i)
 return {customer,garment,tag,location,status,due:day(d),contact:'TEST-00'+(i+1),measurements:'Waist '+(30+i),units:'in',id:String(i)}
})
const storage='selvedge.v1'
let raw=localStorage.getItem(storage)
if(raw===null)localStorage.setItem(storage,raw=JSON.stringify(seed))
let orders=JSON.parse(raw),filter='All',editing,session=0,url,enabled=false
const norm=v=>v.toLowerCase().replace(/[^\p{L}\p{N}\p{M}]/gu,'')
const identity=o=>[o.customer,o.contact,o.tag].filter(Boolean).join(' · ')
const match=(o,q)=>[o.customer,o.contact,o.tag].some(s=>norm(s).includes(norm(q)))
function render(){
 const q=$('#search').value.trim()
 const found=orders.filter(o=>(filter==='All'||o.status===filter)&&match(o,q))
 $('#stats').textContent=orders.filter(o=>o.status!=='Collected').length+' open orders   /   '+orders.filter(o=>o.status==='Ready').length+' ready for pickup'
 $('nav').replaceChildren(...['All',...statuses].map(v=>{
  const b=el('button',v,v===filter?'selected':'');b.onclick=()=>{filter=v;render()};return b
 }))
 $('#summary').textContent=found.length+(q?' possible matches · Verify the physical tag':' orders · Earliest due first')
 $('#list').replaceChildren(...found.sort((a,b)=>(a.due||'z').localeCompare(b.due||'z')).map(o=>{
  const b=el('button','','card'),top=el('div','','row'),bottom=el('div','','row')
  const name=el('div');name.append(el('strong',o.customer||'Unknown customer'),el('p',[o.garment||'Unknown garment',o.contact].filter(Boolean).join(' · ')))
  top.append(name,el('span',o.status||'Unknown','badge s'+statuses.indexOf(o.status)))
  const date=o.due?new Date(o.due+'T12:00').toLocaleDateString('en-GB',{day:'numeric',month:'short',...(o.due.slice(0,4)!==day(new Date()).slice(0,4)?{year:'numeric'}:{})}):'unknown'
  bottom.append(el('b',o.tag||'No tag'),el('div',o.location||'Location unknown'),el('small','Due '+date))
  b.append(top,bottom);b.onclick=()=>openOrder(o);return b
 }))
 if(!found.length)$('#list').append(el('p','No orders found. Try another name, tag or status.'))
}
function duplicates(){
 const same=orders.filter(o=>o.id!==editing&&['customer','contact','tag'].some(k=>norm(o[k])&&norm(o[k])===norm(inputs[k].value)))
 $('#matches').textContent=same.length?'Possible duplicates — verify before saving:\n'+same.map(o=>identity(o)+' · '+o.garment+' · '+o.location).join('\n'):''
}
const dialog=$('dialog'),form=$('form'),check=$('#review input')
function openOrder(o={}){
 session++;editing=o.id;form.reset()
 $('h2').textContent=editing?'Order details':'New order'
 $('#remove').hidden=!editing
 for(const k in inputs)inputs[k].value=o[k]||''
 $('#results').replaceChildren();$('#preview').replaceChildren()
 $('#review').hidden=true;check.required=false
 $('details').open=false;$('#tools').inert=false
 duplicates();dialog.showModal();dialog.scrollTop=0
}
$('#fields').oninput=()=>{duplicates();check.checked=false}
$('#add').onclick=()=>openOrder()
$('#close').onclick=()=>dialog.close()
dialog.onclose=()=>{session++;if(url)URL.revokeObjectURL(url);$('#results').replaceChildren()}
$('#search').oninput=render
const values=()=>Object.fromEntries(Object.entries(inputs).map(([k,n])=>[k,n.value.trim()]))
function commit(next){
 if(localStorage.getItem(storage)!==raw)return alert('Ledger changed in another tab. Reload before editing.')
 try{localStorage.setItem(storage,JSON.stringify(next))}catch{return alert('Storage unavailable. Changes were not saved.')}
 raw=JSON.stringify(next);orders=next;dialog.close();filter='All';$('#search').value='';render()
}
form.onsubmit=e=>{
 e.preventDefault()
 const o=values()
 if(![o.customer,o.contact,o.tag].some(norm))return alert('Enter a customer, contact or tag.')
 o.id=editing||crypto.randomUUID()
 commit([o,...orders.filter(v=>v.id!==editing)])
}
$('#remove').onclick=()=>{if(confirm('Delete this order permanently?'))commit(orders.filter(o=>o.id!==editing))}
render()
$('#tools').hidden=true
$('#mode').textContent='Offline · Manual entry only. Set SARVAM_API_KEY on the server to enable AI.'
fetch('/enabled').then(r=>r.text()).then(v=>{
 if(v==='yes'){
 enabled=true;$('#tools').hidden=false
 $('#mode').textContent='Live · Synthetic data only. Buttons send the selected file, note or order to Sarvam. Compare also sends up to 10 matching orders. Review uncertain names, tags, dates and units. Enter verified details manually.'
 }
}).catch(()=>{})
const upload=$('#upload'),note=$('#note')
upload.onchange=()=>{
 if(url)URL.revokeObjectURL(url)
 $('#preview').replaceChildren()
 const file=upload.files[0];if(!file)return
 const media=el(file.type.startsWith('image/')?'img':'audio')
 media.controls=true;media.src=url=URL.createObjectURL(file);$('#preview').append(media)
}
const names={photo:'Document AI',voice:'Saaras',translate:'Mayura',structure:'Sarvam 105B',speak:'Bulbul'}
for(const button of document.querySelectorAll('[data-act]'))button.onclick=async()=>{
 const token=session
 let action=button.dataset.act,body={note:note.value},source=note.value
 const result=el('article','Working…')
 $('#results').prepend(result);$('#tools').inert=true
 try{
 if(action==='read'){
  const f=upload.files[0]
  if(!f||f.size>6000000)throw Error('Choose a photo or audio clip up to 6 MB.')
  action=f.type.startsWith('image/')?'photo':'voice';source=f.name
  const file=await new Promise((resolve,reject)=>{const r=new FileReader();r.onload=()=>resolve(r.result.split(',')[1]);r.onerror=reject;r.readAsDataURL(f)})
  body={file,mime:f.type}
 }else if(action==='speak'){
  body.note=source=['customer','garment','tag','location','due','status'].filter(k=>inputs[k].value).map(k=>k+' '+inputs[k].value).join('. ')
  if(!source||!confirm('Check the source before generating speech:\n'+source))return result.remove()
 }else if(action==='structure'){
  body.candidates=orders.filter(o=>[o.customer,o.contact,o.tag].some(s=>norm(s)&&norm(source).includes(norm(s)))).slice(0,10)
  source+='\nCandidates: '+(body.candidates.map(identity).join(' / ')||'none')
 }
 if(!body.file&&!body.note?.trim())throw Error('Add a source note first.')
 const r=await fetch('/'+action,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(body)})
 const data=await r.text()
 if(token!==session)return
 if(!r.ok)throw Error(data)
 result.textContent=names[action]+' · Unverified — check for ambiguity or omissions\nSource: '+source+'\n'
 if(action==='speak'){
  const a=el('audio');a.controls=true;a.src='data:audio/wav;base64,'+data;result.append(a)
 }else{
  result.append(el('p',data))
  if(body.file)note.value=data
 }
 $('#review').hidden=false;check.required=true;check.checked=false
 }catch(e){result.textContent=e.message||'Read failed'}
 finally{if(token===session)$('#tools').inert=false}
}
