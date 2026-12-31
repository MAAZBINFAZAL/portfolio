const el = s => document.querySelector(s)
const menu=el('.menu'), nav=el('nav')
function toggle(open){
 menu.setAttribute('aria-expanded',String(open))
 nav.classList.toggle('show',open)
}
menu.onclick=()=>toggle(!nav.classList.contains('show'))
nav.onclick=()=>toggle(false)
document.addEventListener('keydown',e=>{if(e.key==='Escape' && nav.classList.contains('show')){toggle(false);menu.focus()}})
document.querySelectorAll('[data-filter]').forEach(b=>b.onclick=()=>{
 document.querySelectorAll('[data-filter]').forEach(t=>t.setAttribute('aria-pressed',String(b===t)))
 document.querySelectorAll('[data-category]').forEach(t=>t.hidden=b.dataset.filter!=='All'&&t.dataset.category!==b.dataset.filter)
})
if(el('#motor')){
 const update=()=>{const f=el('#front').checked,r=el('#rear').checked
 el('#motor').textContent=f&&r?'Hold position':f?'Reverse away from edge':r?'Drive forward away from edge':({Front:'Charge forward',Rear:'Charge in reverse',None:'Search left for 300 ms'})[el('#target').value]}
 el('.demo').onchange=update
 update()
}
const mid='G-H1FT6S6FNL', key='mbfAnalytics', box=el('#consent')
let loaded=false
function enable(){
 window['ga-disable-'+mid]=false
 if(loaded)return
 loaded=true
 window.dataLayer=window.dataLayer||[]
 function gtag(){window.dataLayer.push(arguments)}
 gtag('consent','default',{analytics_storage:'granted',ad_storage:'denied',ad_user_data:'denied',ad_personalization:'denied'})
 gtag('js',new Date())
 gtag('config',mid,{allow_google_signals:false,allow_ad_personalization_signals:false})
 const script=document.createElement('script')
 script.async=true
 script.src='https://www.googletagmanager.com/gtag/js?id='+mid
 document.head.appendChild(script)
 document.addEventListener('click',e=>{
  const a=e.target.closest('a')
  if(!a||window['ga-disable-'+mid])return
  const event=a.href.includes('calendly.com')?'meeting_link':a.protocol==='mailto:'?'email_link':a.href.endsWith('Resume.pdf')?'resume_click':a.classList.contains('card')?'project_click':null
  if(event)gtag('event',event)
 })
}
let saved
try{saved=localStorage.getItem(key)}catch{}
if(saved==='yes')enable()
else if(!saved)box.hidden=false
el('#settings').onclick=()=>{box.hidden=false;box.querySelector('button').focus()}
box.querySelectorAll('button').forEach(b=>b.onclick=()=>{
 const choice=b.dataset.consent
 try{localStorage.setItem(key,choice)}catch{}
 box.hidden=true
 if(choice==='yes')enable()
 else window['ga-disable-'+mid]=true
})
