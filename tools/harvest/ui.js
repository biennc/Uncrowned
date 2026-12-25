import { start } from './state.js';

export function controls(state,views) {
  const buttons=[...document.querySelectorAll('[data-view]')];
  const play=document.getElementById('play');
  const speed=document.getElementById('speed');
  const screen=document.getElementById('screen');
  const status=document.getElementById('activity');
  const reduced=matchMedia('(prefers-reduced-motion: reduce)');
  function show(button) {
    const key=button.dataset.view;
    if (key==='follow') state.time=start;
    views.select(key,reduced.matches);
    buttons.forEach(item=>item.setAttribute('aria-pressed',String(button===item)));
  }
  for(const button of buttons) button.onclick=()=>show(button);
  play.onclick=()=>{
    state.running=!state.running;
    play.title=state.running?'Tạm dừng (Space)':'Tiếp tục (Space)';
    play.setAttribute('aria-label',state.running?'Tạm dừng':'Tiếp tục');
    document.getElementById('playIcon').setAttribute('d',state.running
      ?'M7 5h3v14H7zM14 5h3v14h-3z':'M6 4L20 12L6 20Z');
  };
  const rates=[1,2,.5];
  speed.onclick=()=>{
    state.rate=rates[(rates.indexOf(state.rate)+1)%rates.length];
    speed.textContent=state.rate+'×';
  };
  if(!document.fullscreenEnabled) screen.hidden=true;
  screen.onclick=async()=>{
    if(document.fullscreenElement) await document.exitFullscreen();
    else await document.documentElement.requestFullscreen();
  };
  document.addEventListener('fullscreenchange',()=>{
    screen.title=document.fullscreenElement?'Thoát toàn màn hình':'Toàn màn hình';
    screen.setAttribute('aria-label',screen.title);
  });
  window.addEventListener('keydown',event=>{
    if(event.repeat || event.altKey || event.ctrlKey || event.metaKey) return;
    if(event.code==='Space' && event.target.tagName!=='BUTTON'){
      event.preventDefault();
      play.click();
    }
    if(/^[1234]$/.test(event.key)) show(buttons[Number(event.key)-1]);
  });
  let last;
  return ()=>{
    const activity=!state.running?'Tạm dừng' : state.walking>.01
      ? (state.load>.5?'Đang gùi lúa':'Trở lại ruộng')
      : (state.actor.x>0?'Giao lúa tại kho':'Nhận lúa tại ruộng');
    if(activity!==last) status.textContent=last=activity;
  };
}
