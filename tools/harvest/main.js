import * as T from 'three';
import { state, tick } from './state.js';
import { world } from './world.js';
import { cameras } from './cameras.js';
import { controls } from './ui.js';
import { lighting } from './lighting.js';

function run() {
  const canvas=document.getElementById('stage');
  const renderer=new T.WebGLRenderer({canvas,alpha:false});
  renderer.setClearAlpha(0);
  renderer.shadowMap.enabled=true;
  renderer.shadowMap.type=T.PCFSoftShadowMap;
  renderer.toneMapping=T.NeutralToneMapping;
  renderer.toneMappingExposure=1.09;
  const draw=lighting(renderer);
  const stage=world();
  const views=cameras(canvas,tick(0));
  const hud=controls(state,views);
  function resize(){
    const pixelBudget=Math.sqrt(2200000/(canvas.clientWidth*canvas.clientHeight));
    renderer.setPixelRatio(Math.min(window.devicePixelRatio,2,pixelBudget));
    renderer.setSize(canvas.clientWidth,canvas.clientHeight,false);
    views.resize();
  }
  const observer=new ResizeObserver(resize);
  observer.observe(canvas);
  resize();
  let previous=performance.now();
  function frame(now) {
    const dt=Math.min(.25,Math.max(0,(now-previous)*.001));
    previous=now;
    stage.update(tick(dt));
    views.update(dt);
    hud();
    draw(stage.scene,views.camera);
  }
  renderer.setAnimationLoop(frame);
}
try { run(); }
catch(error) {
  console.error(error);
  const message=document.getElementById('error');
  message.hidden=false;
  message.textContent='Không mở được cảnh 3D. Hãy dùng trình duyệt hỗ trợ WebGL 2 và bật tăng tốc đồ họa.';
}
