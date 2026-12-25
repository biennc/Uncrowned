import * as T from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
import { farm, granary } from './state.js';

// Angle from the Z axis, elevation above the table, minimum spans in world units.
const views = {
  all:    { focus: [0,1.29,0],                     yaw: .177, pitch: .494, w:15.92, h:11.52 },
  field:  { focus: [farm.x,.57,farm.z],           yaw: -.55, pitch: .47, w:7.5, h:5.65 },
  barn:   { focus: [granary.x,2,granary.z+.37],   yaw: .097, pitch: .32, w:7.5, h:6.65 },
  follow: { focus: [0,.97,0],                     yaw: .49, pitch: .242, w:2.52, h:2.86 },
};

export function cameras(canvas,state) {
  const camera=new T.OrthographicCamera(-9,9,6,-6,.1,68);
  const controls=new OrbitControls(camera,canvas);
  controls.enableDamping=true;
  controls.dampingFactor=.16;
  controls.minPolarAngle=.13;
  controls.maxPolarAngle=Math.PI/2-.085;
  controls.rotateSpeed=.61;
  controls.zoomSpeed=.85;
  controls.screenSpacePanning=true;
  const previous=new T.Vector3(), delta=new T.Vector3();
  let tween;
  function updateBounds() {
    const rect=canvas.getBoundingClientRect();
    const ratio=rect.width/rect.height;
    const halfHeight=Math.max(views.all.h/2,views.all.w/ratio/2);
    camera.top=halfHeight;
    camera.bottom=-halfHeight;
    camera.right=halfHeight*ratio;
    camera.left=-camera.right;
    controls.minZoom=.62;
    controls.maxZoom=halfHeight*2/1.2;
    camera.updateProjectionMatrix();
  }
  function focus(view) {
    const target=new T.Vector3(...view.focus);
    if(view===views.follow) target.add(state.actor);
    return target;
  }
  function presetZoom(view) {
    return Math.min((camera.right*2)/view.w,(camera.top*2)/view.h);
  }
  function apply(to, weight) {
    const target=focus(to.view);
    const yaw=T.MathUtils.lerp(to.yaw,to.yaw+to.arc,weight);
    const angle=T.MathUtils.lerp(to.pitch,to.view.pitch,weight);
    const dir=new T.Vector3().setFromSphericalCoords(24,Math.PI/2-angle,yaw);
    controls.target.lerpVectors(to.from,target,weight);
    camera.position.copy(controls.target).add(dir);
    camera.zoom=Math.exp(T.MathUtils.lerp(Math.log(to.zoom),Math.log(presetZoom(to.view)),weight));
    camera.updateProjectionMatrix();
    previous.copy(state.actor);
  }
  function select(key,instant=false) {
    if(!(key in views)) return;
    state.camera=key;
    controls.enablePan=key!=='follow';
    const view=views[key];
    const yaw=controls.getAzimuthalAngle();
    const arc=T.MathUtils.euclideanModulo(view.yaw-yaw+Math.PI,Math.PI*2)-Math.PI;
    tween={view,yaw,arc,pitch:Math.PI/2-controls.getPolarAngle(),zoom:camera.zoom,from:controls.target.clone(),t:0};
    if(instant){
      apply(tween,1);
      tween=null;
      controls.update();
    }
  }
  controls.addEventListener('start',()=>{ tween=null; });
  function update(dt) {
    if(tween){
      tween.t+=dt;
      const v=T.MathUtils.smootherstep(tween.t,0,.72);
      apply(tween,v);
      if(v>=1) tween=null;
    } else if(state.camera==='follow'){
      delta.copy(state.actor).sub(previous);
      controls.target.add(delta);
      camera.position.add(delta);
    }
    previous.copy(state.actor);
    controls.update();
  }
  function resize() {
    updateBounds();
    camera.zoom=presetZoom(views[state.camera]);
    camera.updateProjectionMatrix();
  }
  updateBounds();
  select('all',true);
  return {camera,update,select,resize};
}
