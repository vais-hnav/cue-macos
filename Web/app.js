'use strict'
const $ = s=>document.querySelector(s)
const modal=$('#modal'), main=$('#main')
const paths={
 cues:'M3 7h5m5 0h8M3 17h10m5 0h3 M13 7a2.5 2.5 0 1 1-5 0 2.5 2.5 0 1 1 5 0M18 17a2.5 2.5 0 1 1-5 0 2.5 2.5 0 1 1 5 0',
 inbox:'M3 13l3-9h12l3 9v6a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1zM3 13h5l2 3h4l2-3h5',
 history:'M3 11a9 9 0 1 1 2 7M3 5v6h6M12 7v5l3 2',
 folder:'M3 6a2 2 0 0 1 2-2h5l2 3h7a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2zM9 13h6m-3-3v6',
 settings:'M10 3h4l.6 2 2.1 1.2 2-.4 2 3.4-1.5 1.5v2.6l1.5 1.5-2 3.4-2-.4-2.1 1.2-.6 2h-4l-.6-2-2.1-1.2-2 .4-2-3.4 1.5-1.5v-2.6L3.3 9.2l2-3.4 2 .4L9.4 5zM15.2 12a3.2 3.2 0 1 1-6.4 0 3.2 3.2 0 1 1 6.4 0',
 plus:'M12 5v14M5 12h14',x:'M6 6l12 12M6 18L18 6',check:'M4 12l5 5L20 6',
 plane:'M21 3c-1-1-3-.2-4 1l-4.5 4.5-8-1-2 2 7 3.5-3.7 4-2.8-.2-1 1 3.2 1.2L7 22l1-1-.3-2.8 4-3.8 3.5 7 2-2-1-8L21 6c1-1 1-2 0-3Z',
 box:'M3 7l9-5 9 5v10l-9 5-9-5zM3 7l9 5 9-5M12 12v10M7.5 4.5l9 5',
 case:'M4 7h16a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V9a2 2 0 0 1 2-2M8 7V5a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2M2 12q10 4 20 0M12 13v3',
 receipt:'M5 3l2 1.5L9.5 3 12 4.5 14.5 3 17 4.5 19 3v18l-2-1.5-2.5 1.5-2.5-1.5L9.5 21 7 19.5 5 21zM9 9h6M9 13h5',
 bell:'M4 17c5-6-1-13 8-13s3 7 8 13zM10 20q2 2 4 0M12 2v2',
 star:'M12 2l3 7 7 .5-5.3 5 1.5 7-6.2-3.7-6.2 3.7 1.5-7L2 9.5 9 9z',
 calendar:'M5 5h14q2 0 2 2v12q0 2-2 2H5q-2 0-2-2V7q0-2 2-2M7 3v4m10-4v4M3 10h18',
 cart:'M2 4h3l3 12h11l3-9H6M10 20h-1m10 0h-1',
 upload:'M4 15v4q0 1 1 1h14q1 0 1-1v-4M12 15V3m-5 5 5-5 5 5',
 paste:'M8 5H6a2 2 0 0 0-2 2v12q0 2 2 2h12q2 0 2-2V7q0-2-2-2h-2M9 3h6v4H9zM8 12h8M8 16h6',
 arrow:'M4 5v6q0 3 3 3h12m-5-5 5 5-5 5',right:'M5 12h14m-6-6 6 6-6 6',
 more:'M5 12h.1m6.9 0h.1m6.9 0h.1',
 lock:'M6 10h12q2 0 2 2v7q0 2-2 2H6q-2 0-2-2v-7q0-2 2-2M8 10V7a4 4 0 1 1 8 0v3M12 14v3',
 file:'M5 3h9l5 5v13H5zM13 3v6h6M9 13h6M9 17h4'
}
const icons=['bell','plane','box','case','receipt','calendar','star','cart']
const esc=s=>String(s??'').replace(/[&<>"']/g,x=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[x]))
const icon=(k,n=18)=>`<svg width="${n}" height="${n}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="${k==='more'?3.4:1.75}" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="${paths[k]||paths.bell}"/></svg>`
const tile=k=>`<span class="tile ${esc(k)}">${icon(k,22)}</span>`
const btn=(a,t,k='',cls='btn',id='')=>`<button type="button" class="${cls}" data-a="${a}" data-id="${esc(id)}">${k?icon(k,17):''}${t}</button>`
const ctl=(a,k,title,id='')=>`<button type="button" data-a="${a}" data-id="${id}" title="${title}" aria-label="${title}" class="icon">${icon(k)}</button>`
const toggle=(a,on,id='',name='Enable cue')=>`<button type="button" class="toggle ${on?'on':''}" data-a="${a}" data-id="${id}" role="switch" aria-label="${esc(name)}" aria-checked="${on}"></button>`
const post=(action,params={})=>window.webkit.messageHandlers.cue.postMessage({action,...params})
let state, db, page='cues',filter='All',selected='bell',timer,mode=''
const sample='BOARDING PASS\nYour flight to Lisbon is confirmed.\nBerlin (BER) → Lisbon (LIS)\nFlight CU 802 • Gate B12 • Seat 14A\nBooking reference CK829L.'
let query=''
const formatted=time=>new Date(time*1000).toLocaleString('en-GB',{month:'short',day:'numeric',hour:'2-digit',minute:'2-digit'})
const when=c=>formatted(c.time)
const inboxTab=c=>c.done?'Done':c.snoozedUntil?'Snoozed':'Open'
const activityTab=c=>c.error?'Errors':c.cue?'Matches':'No match'
const counts=()=>db.checks.filter(c=>c.cue&&inboxTab(c)==='Open').length
const tabs=opts=>`<div class="tabs">${opts.map(t=>btn('filter',t,'',filter===t?'sel':'',t)).join('')}</div>`
const empty=(k,t,p,b='')=>`<div class="empty">${tile(k)}<h3>${t}</h3><p>${p}</p>${b}</div>`
function render(){
 $('#nav').innerHTML=[['cues','My cues'],['inbox','Inbox'],['history','Activity']].map(([k,t])=>btn('page',t+(k==='inbox'&&counts()?`<small>${counts()}</small>`:''),k,'side '+(page===k?'sel':''),k)).join('')
 $('#folder').innerHTML=btn('source',`<span class="cut">${esc(state.watchError||db.folder?.split('/').pop()||'Watch folder')}</span>`,'folder','side')
 $('#settings').innerHTML=btn('settings','Settings','settings','side')
 $('#status').innerHTML=(state.working?`<div class="pending"><div class="spinner"></div><span class="cut">Checking ${esc(state.working)}${state.queued?' +'+state.queued:''}</span></div>`:'')+btn('settings',`<span class="dot ${state.ready?'':'off'}"></span>${state.ready?'On-device AI':'AI unavailable'}`,'','side')
 let html=''
 if(page==='cues'){
  const active=db.cues.filter(c=>c.enabled).length
  const items=db.cues.filter(c=>filter==='All'||c.enabled===(filter==='Active'))
  html=`<header><div><h1>My cues</h1><p>Get a reminder when a document matches an event.</p></div>${btn('new','New cue','plus','btn dark')}</header>
  <section class="hero"><img src="ticket.svg" alt=""><div class="copy"><h2>${state.working?'Checking document…':'Check a document'}</h2><p>Find the best matching cue in a screenshot, PDF or text, right on your Mac.</p>
  <div class="flex">${btn('file','Choose file','upload','btn dark')}${btn('paste','Paste text','paste')}${btn('sample','Try sample '+icon('right',14),'','link')}</div></div></section>
  <div class="toolbar"><h2>Events <span class="muted"> · &nbsp;${active} active</span></h2>${tabs(['All','Active','Paused'])}</div>
  <div class="list">${items.map(c=>`<div class="row ${c.enabled?'':'paused'}"><button class="item" data-a="edit" data-id="${c.id}">${tile(c.icon)}<span class="words"><span class="title">${esc(c.condition)}</span><span class="sub">${icon('arrow',15)}${esc(c.reminder)}</span></span></button>${toggle('toggle',c.enabled,c.id,c.condition)}${ctl('edit','more','Edit or delete',c.id)}</div>`).join('')||empty('cues',filter==='All'?'Create your first cue':'No '+filter.toLowerCase()+' cues','Choose an event and the reminder you want to see.',btn('new','New cue','plus','btn dark'))}</div>
  `
 } else {
  const inbox=page==='inbox'
  const search=$('#search')
  const selection=search&&document.activeElement===search?[search.selectionStart,search.selectionEnd]:null
  html=`<header><div><h1>${inbox?'Inbox':'Activity'}</h1><p>${inbox?'Reminders from your matching documents.':'Recent document checks, including misses and errors.'}</p></div>${btn('file','Check file','upload','btn dark')}</header>
  <div class="flex"><input type="search" id="search" aria-label="Search checks" placeholder="Search files, cues and excerpts" maxlength="160" value="${esc(query)}"><span id="count" role="status" class="muted"></span></div>
  <div class="toolbar">${inbox?tabs(['Open','Snoozed','Done']):tabs(['All','Matches','No match','Errors'])}${inbox?'':btn('clear','Clear history','','link')}</div>
  <div class="list"></div>`
  main.innerHTML='<div class="page">'+html+'</div>'
  $('#search').oninput=e=>{query=e.target.value;renderChecks()}
  if(selection){$('#search').focus({preventScroll:true});$('#search').setSelectionRange(...selection)}
  renderChecks()
  return
 }
 main.innerHTML='<div class="page">'+html+'</div>'
}
function renderChecks(){
 const inbox=page==='inbox'
 const words=query.trim().toLowerCase().split(/\s+/)
 const items=db.checks.filter(c=>{
  if(inbox?(!c.cue||inboxTab(c)!==filter):(filter!=='All'&&activityTab(c)!==filter))return false
  const text=[c.name,c.cue?.condition,c.cue?.reminder,c.excerpt,c.error,c.origin].join(' ').toLowerCase()
  return words.every(w=>text.includes(w))
 })
 if(filter==='Snoozed')items.sort((a,b)=>a.snoozedUntil-b.snoozedUntil)
 $('#count').textContent=items.length+(items.length===1?' result':' results')
 const noResults=query.trim()?empty(page,'No results','Try another search or switch filters.',btn('resetSearch','Clear search')):
  filter==='Snoozed'?empty('bell','Nothing snoozed','Open a reminder and choose Snooze to bring it back later.'):
  !inbox&&filter!=='All'?empty(page,'No checks in this view','Choose All to see other checks.'):
  empty(page,filter==='Done'?'No completed reminders':inbox?'You’re caught up':'No checks yet','Check a document or try a sample to see how Cue works.',btn('sample','Try sample','plane','btn gold'))
 $('.list').innerHTML=items.map(c=>{
  const subtitle=inbox?c.name:c.error?'Couldn’t check':c.cue?.condition||'No match'
  const stamp=c.snoozedUntil?'Returns '+formatted(c.snoozedUntil):when(c)
  return `<div class="row"><button class="item" data-a="detail" data-id="${esc(c.id)}">${tile(c.cue?.icon||'file')}<span class="words"><span class="title">${esc(inbox?c.cue.reminder:c.name)}</span><span class="sub">${esc(subtitle)} · ${stamp}</span></span></button>${inbox?btn('done',c.done?'Reopen':'Done',c.done?'':'check','btn',c.id):ctl('detail','more','View details',c.id)}</div>`
 }).join('')||noResults
}
function toast(text){
 const t=$('#toast'); (modal.open?modal:document.body).append(t)
 t.textContent=text;t.classList.add('active');clearTimeout(timer)
 timer=setTimeout(()=>{t.classList.remove('active');document.body.append(t)},3400)
}
function closeModal(){document.body.append($('#toast'));modal.close();mode=''}
function popup(title,body,kind=''){
 document.body.append($('#toast'));mode=kind
 modal.innerHTML=`<div class="toolbar"><h2>${title}</h2>${ctl('close','x','Close')}</div>`+body
 if(!modal.open)modal.showModal()
 modal.scrollTop=0
}
function edit(id){
 const c=db.cues.find(c=>c.id===id); selected=c?.icon||'bell'
 popup(c?'Edit cue':'New cue',`<form id="edit" data-id="${id||''}">
 <label for="condition">When a document shows</label><input id="condition" required maxlength="120" placeholder="A hotel reservation is confirmed" value="${esc(c?.condition)}">
 <label for="reminder">Remind me to</label><input id="reminder" required maxlength="180" placeholder="Ask for a quiet room" value="${esc(c?.reminder)}">
 <label>Icon</label><div class="choices">${icons.map(k=>`<button type="button" aria-label="${k}" data-a="icon" data-id="${k}" class="tile ${k} ${k===selected?'sel':''}">${icon(k,20)}</button>`).join('')}</div>
 <div class="foot">${c?btn('delete','Delete','','link danger',c.id):''}<div class="space"></div>${btn('close','Cancel')}<button class="btn dark" type="submit">${c?'Save changes':'Create cue'}</button></div></form>`)
 $('#condition').focus()
}
function detail(id){
 const c=db.checks.find(c=>c.id===id);if(!c)return
 popup(c.error?'Check failed':c.cue?'Cue matched':'No match',`
 ${c.cue?`<div class="result">${tile(c.cue.icon)}<div class="words"><div class="title">${esc(c.cue.reminder)}</div><p>${esc(c.cue.condition)}</p></div></div>`:`<p>${esc(c.error||'No active cue matched this document. Check the original if you expected a match.')}</p>`}
 <label class="cut">${esc(c.name)} · ${when(c)}</label>
 ${c.excerpt?`<p class="muted">Source excerpt</p><div class="excerpt">${esc(c.excerpt)}</div>`:''}
 ${c.cue&&!c.done?`<div class="defer">${c.snoozedUntil?`<p>Returns ${formatted(c.snoozedUntil)}</p>${btn('now','Return now','','btn',id)}`:`<p>Snooze</p>${btn('hour','1 hour','','btn',id)}${btn('tomorrow','Tomorrow at 9 am','','btn',id)}`}</div>`:''}
 <div class="foot">${btn('forget','Remove','','link danger',id)}<div class="space"></div>${c.path?btn('reveal','Show in Finder','','btn',id):''}${c.cue?btn('done',c.done?'Reopen':'Mark done',c.done?'':'check','btn dark',id):btn('close','Close','','btn dark')}</div>`)
}
function settings(){
 popup('Settings',`
 <div class="switchline"><div><h3>Mac notifications</h3><p>Show a private alert for folder matches and returning reminders.</p></div>${toggle('alerts',db.alerts,'','Mac notifications')}</div>
 <div class="switchline"><div><h3>Watched folder</h3><p>${esc(db.folder||'No folder connected')}</p></div>${btn('source','Manage')}</div>
 <div class="switchline"><div><h3>${state.ready?'On-device AI is ready':'Apple Intelligence unavailable'}</h3><p>${state.ready?'Cue uses Apple’s local language model and Vision.':'Enable Apple Intelligence in System Settings and wait for the model to download.'} Write cues in English. Each file produces at most one reminder. AI can miss events or suggest the wrong one.</p></div></div>
 <div class="switchline"><div><h3>Reading limits</h3><p>Images, PDFs, TXT and Markdown up to 24 MB. Cue checks the first 4,500 characters from up to five pages.</p></div></div>
 <div class="switchline"><div><h3>Local data</h3><p>Cue keeps filenames, dates, folder indexes and up to 650 characters plus the path for matches in Application Support/Cue. Open and snoozed reminders stay until removed. Up to 200 other checks are retained.</p></div></div>`,'settings')
}
function go(k){closeModal();page=k;query='';filter=k==='inbox'?'Open':'All';render();main.scrollTop=0}
function confirmAction(title,text,label,action,id){
 popup(title,`<p>${text}</p><div class="foot">${btn('close','Cancel')}${btn(action,label,'','btn danger',id)}</div>`)
}
document.addEventListener('click',e=>{
 const b=e.target.closest('button[data-a]'); if(!b)return
 const {a,id}=b.dataset
 switch(a){
 case 'page':go(id);break
 case 'resetSearch':query='';$('#search').value='';renderChecks();$('#search').focus();break
 case 'hour':case 'tomorrow':case 'now':closeModal();post('snooze',{id,until:a});break
 case 'filter':filter=id;render();break
 case 'new':edit();break
 case 'edit':edit(id);break
 case 'icon':selected=id;$('.choices .sel').classList.remove('sel');b.classList.add('sel');break
 case 'close':closeModal();break
 case 'delete':confirmAction('Delete cue?','Existing reminders will stay in your inbox.','Delete cue','removeCue',id);break
 case 'removeCue':closeModal();post('delete',{id});break
 case 'settings':settings();break
 case 'paste':popup('Check text',`<form id="paste"><textarea id="text" rows="8" maxlength="4500" required placeholder="Paste an email, message or note…"></textarea><div class="foot">${btn('close','Cancel')}<button class="btn dark" type="submit">Check text</button></div></form>`);$('#text').focus();break
 case 'sample':post('text',{text:sample,sample:'yes'});break
 case 'source':popup('Watch a folder',`<p>Cue checks new or changed files in one folder while the app runs, even with its window closed. Existing files and subfolders are skipped.</p><br><p>Choose a dedicated local folder for documents you want checked. Use Settings to enable Mac notifications.</p>${db.folder?`<div class="excerpt">${esc(db.folder)}</div>`:''}<div class="foot">${db.folder?btn('stop','Stop watching','','btn danger'):btn('close','Cancel')}${btn('folder',db.folder?'Change folder':'Choose folder','folder','btn dark')}</div>`);break
 case 'clear':confirmAction('Clear history?','Remove all completed reminders, errors and unmatched checks, including hidden results. Open and snoozed reminders and original files will stay.','Clear history','erase');break
 case 'erase':closeModal();post('clear');break
 case 'detail':detail(id);break
 case 'forget':confirmAction('Remove this check?','This also removes its reminder. Your original document will stay untouched.','Remove','eraseOne',id);break
 case 'eraseOne':closeModal();post('forget',{id});break
 case 'folder':case 'stop':case 'done':closeModal();post(a,{id});break
 default:post(a,{id})
 }
})
document.addEventListener('submit',e=>{
 e.preventDefault()
 if(e.target.id==='edit'){
  const condition=$('#condition').value.trim(),reminder=$('#reminder').value.trim()
  if(!condition||!reminder)return toast('Fill in both fields.')
  post('save',{id:e.target.dataset.id,condition,reminder,icon:selected})
 }else{
  const text=$('#text').value.trim();if(!text)return toast('Paste some text first.')
  closeModal();post('text',{text})
 }
})
modal.addEventListener('cancel',e=>{e.preventDefault();closeModal()})
window.receive=(event,value)=>{
 if(event==='state'){state=value;db=state.db;render();if(mode==='settings')settings()}
 if(event==='saved'){go('cues');toast('Cue saved')}
 if(event==='toast')toast(value)
 if(event==='find'&&!modal.open){
  if(page==='cues')go('history')
  $('#search').focus();$('#search').select()
 }
 if(event==='edit'&&!modal.open)edit()
 if(event==='inbox'&&!modal.open)go('inbox')
 if(event==='result'){
  if(modal.open)toast('Check finished. See Activity for details.')
  else detail(value)
 }
}
window.addEventListener('focus',()=>post('refresh'))
post('init')
