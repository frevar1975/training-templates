
(function(){
'use strict';
function init(){
  const steps=[...document.querySelectorAll('article')].filter(a=>a.querySelector('h2,h3')&&!a.closest('details.ab650-visual-guide'));
  if(!steps.length)return;
  const checklist=steps.map(s=>s.querySelector('input[type=checkbox][data-step], input[type=checkbox].check, input[type=checkbox].done'));
  const heading=s=>s.querySelector('h2,h3')?.textContent.trim()||'Paso';
  const root=steps[0].parentElement;
  const nav=document.createElement('div');nav.className='ab650-present-toolbar';nav.id='ab650-present-toolbar';nav.setAttribute('role','region');nav.setAttribute('aria-label','Navegación de los pasos');
  nav.innerHTML='<div class="ab650-present-top"><h2>Guía de ejecución</h2><span class="ab650-present-counter" role="status"></span></div><div class="ab650-present-progress" role="progressbar" aria-label="Pasos completados" aria-valuemin="0"><div></div></div><div class="ab650-present-nav" aria-label="Ir a un paso"></div><div class="ab650-present-controls"><button type="button" class="ab650-prev">← Anterior</button><button type="button" class="ab650-next">Siguiente →</button><button type="button" class="ab650-compact" aria-pressed="true">Paso a paso</button><button type="button" class="ab650-all" aria-pressed="false">Todos los pasos</button></div><p class="ab650-current-title"></p>';
  root.insertBefore(nav,steps[0]);
  const navItems=nav.querySelector('.ab650-present-nav'),progress=nav.querySelector('.ab650-present-progress'),counter=nav.querySelector('.ab650-present-counter');
  let active=0,compact=true;
  const domain=new URLSearchParams(location.hash.slice(1)).get('tenant')||'sin-tenant-global';
  const key='ab650-present-step-v2:'+location.pathname+':'+domain;
  let saved=null;
  try{saved=JSON.parse(localStorage.getItem(key)||'null')}catch{}
  if(Array.isArray(saved?.checks)&&saved.checks.length===checklist.length){
    checklist.forEach((checkbox,i)=>{if(checkbox&&checkbox.checked!==!!saved.checks[i]){checkbox.checked=!!saved.checks[i];checkbox.dispatchEvent(new Event('change',{bubbles:true}))}});
    if(Number.isInteger(saved.active)&&saved.active>=0&&saved.active<steps.length)active=saved.active;
    if(typeof saved.compact==='boolean')compact=saved.compact;
  }
  function update(){
    const total=checklist.filter(Boolean).length,n=checklist.filter(c=>c?.checked).length;
    counter.textContent=n+' de '+total+' pasos marcados';
    progress.setAttribute('aria-valuemax',total||1);progress.setAttribute('aria-valuenow',n);
    progress.firstElementChild.style.width=(total?Math.round(n/total*100):0)+'%';
    [...navItems.children].forEach((b,i)=>{b.classList.toggle('is-complete',!!checklist[i]?.checked);b.setAttribute('aria-label','Paso '+(i+1)+': '+heading(steps[i])+(checklist[i]?.checked?' · marcado':''))});
    try{localStorage.setItem(key,JSON.stringify({checks:checklist.map(c=>!!c?.checked),active,compact}))}catch{}
  }
  function show(i,scroll){
    active=Math.max(0,Math.min(i,steps.length-1));
    steps.forEach((s,n)=>{s.classList.toggle('ab650-step-hidden',compact&&n!==active);s.classList.toggle('ab650-step-current',compact&&n===active)});
    [...navItems.children].forEach((b,n)=>{if(n===active)b.setAttribute('aria-current','step');else b.removeAttribute('aria-current')});
    nav.querySelector('.ab650-prev').disabled=active===0;nav.querySelector('.ab650-next').disabled=active===steps.length-1;
    nav.querySelector('.ab650-compact').setAttribute('aria-pressed',String(compact));nav.querySelector('.ab650-all').setAttribute('aria-pressed',String(!compact));
    nav.querySelector('.ab650-current-title').textContent='Paso '+(active+1)+' de '+steps.length+' · '+heading(steps[active]);
    update();
    if(scroll)nav.scrollIntoView({block:'start'});
  }
  steps.forEach((s,i)=>{
    s.classList.add('ab650-present-step');
    const button=document.createElement('button');button.type='button';button.textContent=String(i+1).padStart(2,'0');button.title=heading(s);button.addEventListener('click',()=>{compact=true;show(i,true)});navItems.append(button);
    const row=document.createElement('div');row.className='ab650-step-actions';
    const prev=document.createElement('button'),next=document.createElement('button');prev.type=next.type='button';prev.textContent='← Anterior';next.textContent=i===steps.length-1?'Fin de la guía':'Siguiente →';prev.disabled=i===0;next.disabled=i===steps.length-1;
    prev.onclick=()=>{compact=true;show(i-1,true)};next.onclick=()=>{compact=true;show(i+1,true)};row.append(prev,next);s.append(row);
  });
  nav.querySelector('.ab650-prev').onclick=()=>{compact=true;show(active-1,true)};
  nav.querySelector('.ab650-next').onclick=()=>{compact=true;show(active+1,true)};
  nav.querySelector('.ab650-compact').onclick=()=>{compact=true;show(active,false)};
  nav.querySelector('.ab650-all').onclick=()=>{compact=false;show(active,false)};
  const header=document.querySelector('body>header');
  if(header){const jump=document.createElement('button');jump.type='button';jump.className='ab650-steps-jump';jump.textContent='Ir a los pasos ↓';jump.onclick=()=>nav.scrollIntoView({block:'start'});header.append(jump)}
  document.addEventListener('change',e=>{if(checklist.includes(e.target))update()});
  // Respect the original sidebar anchors and checklist reset actions.
  document.addEventListener('click',e=>{
    const a=e.target.closest('a[href^="#"]');if(a){const id=a.getAttribute('href').slice(1);const index=steps.findIndex(s=>s.id===id);if(index>=0){e.preventDefault();compact=true;show(index,true)}}
    if(e.target.closest('button'))setTimeout(update,0)
  });
  addEventListener('keydown',e=>{if(e.key==='Escape'&&window.parent!==window)window.parent.postMessage('ab650-close-viewer','*')});
  const id=location.hash.slice(1),index=steps.findIndex(s=>s.id&&s.id===id);if(index>=0)active=index;
  show(active,false);
}
if(document.readyState==='loading')document.addEventListener('DOMContentLoaded',init);else init();
})();
