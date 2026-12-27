// Keep diary text separate from the general web transcription route.
export async function readDiary(form,api,wait){
 form.set('instructions','One tailoring notebook page. Extract only added handwritten pen strokes. Ignore all preprinted headings, logos, ads, ruled lines, calendars, page numbers, months, weekday names and dates even if the ink colours match. If handwriting overlaps print, mark uncertainty with [?]. Never complete a character by guessing.')
 form.set('schema',JSON.stringify({type:'object',properties:{
   lines:{type:'array',description:'Only handwritten measurement lines, in order. Exclude names and contact details. Preserve the exact shorthand in original script, units if explicitly written, spaces in mixed fractions, plus signs and parentheses. No expansions, arithmetic or inferred units.',items:{type:'string'}},
   ambiguous:{type:'boolean',description:'True if uncertain about any pen stroke or separation from print.'}
 }}))
 const base='doc-ai/v1/job/'
 const {job_id}=await api(base+'extract',form)
 if(!job_id)throw Error('Missing job')
 const job=base+encodeURIComponent(job_id)
 for(let i=0;i<30;i++){
  await wait(3000)
  const {status}=await api(job+'/status')
  if(['failed','rejected','partially_completed'].includes(status))throw Error('Incomplete extraction')
  if(status!=='completed')continue
  const {result}=await api(job+'/results')
  if(!Array.isArray(result?.lines))throw Error('Unreadable diary')
  const text=result.lines.filter(s=>typeof s==='string'&&s.trim()).join('\n')
  if(!text.trim())throw Error('Unreadable diary')
  return JSON.stringify({text,uncertain:result.ambiguous!==false||text.includes('?')})
 }
 throw Error('Document timeout')
}
