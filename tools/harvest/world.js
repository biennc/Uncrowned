import * as T from 'three';
import { barn } from './barn.js';
import { createCarrier } from './character.js';
import { field, sheaf, wind } from './field.js';
import { bake, contact, group, random } from './geo.js';
import { ground } from './ground.js';
import { landscape } from './landscape.js';
import { farm, granary } from './state.js';

export function models(compact = false) {
  const store = bake(barn());
  const paddy = field(compact);
  const person = createCarrier(compact);
  bake(person.root, 'Carrier', (node) => node.name.startsWith('carrier_'));
  return { store, paddy, person };
}

function sunshine(scene) {
  scene.add(new T.HemisphereLight(0xe2f2ff,0xf1bd99,1.07));
  const sun = new T.DirectionalLight(0xffedc3,3.24);
  sun.position.set(-7.2,9.1,5.1);
  sun.castShadow=true;
  sun.shadow.mapSize.set(2048,2048);
  Object.assign(sun.shadow.camera,{left:-8,right:8,top:7.7,bottom:-7.7,near:1,far:26});
  sun.shadow.normalBias=.011;
  sun.shadow.bias=-.00018;
  sun.shadow.radius=2;
  scene.add(sun);
  const rim = new T.DirectionalLight(0xffdfa3,.82);
  rim.position.set(1,3,-6);
  scene.add(rim);
  const fill = new T.DirectionalLight(0xfff6ea,.42);
  fill.position.set(7,3,2);
  scene.add(fill);
}

function floatingPollen(scene,rng) {
  const count=110;
  const geo=new T.BufferGeometry();
  const vertices=new T.BufferAttribute(new Float32Array(count*3),3);
  const seeds=Array.from({length:count},()=>[(rng()-.5)*12, rng()*2.9+.2,(rng()-.5)*6, rng()*8]);
  geo.setAttribute('position',vertices);
  const motes=new T.Points(geo,new T.PointsMaterial({
    color:0xffed92,transparent:true,opacity:.71,depthWrite:false,size:2.3,
  }));
  motes.frustumCulled=false;
  scene.add(motes);
  return time=>{
    seeds.forEach(([x,y,z,a],i)=>{
      vertices.setXYZ(i,x+.71*Math.sin(.51*time+a),y+.34*Math.sin(.81*time+a),z+.44*Math.cos(.93*time+a));
    });
    vertices.needsUpdate=true;
  };
}

export function world() {
  const scene=new T.Scene();
  const island=group(scene);
  const rng=random(433);
  const shadow=contact(scene,0,-1.22,.12,9.4,6.7);
  shadow.material=shadow.material.clone();
  shadow.material.uniforms.shadowTint.value.set(.004,.016,.02,.9);
  sunshine(scene);
  const water=ground(island);
  landscape(island);
  const {store,paddy,person}=models();
  store.position.set(granary.x,.006,granary.z);
  store.rotation.y=granary.angle;
  paddy.position.set(farm.x,0,farm.z);
  const windTime={value:0};
  wind(paddy.getObjectByName('Ripe rice'),windTime);
  island.add(store,paddy,person.root);
  const shade=contact(island,0,.027,0,.48,.39);
  contact(island,granary.x,.022,granary.z,3.45,2.99).rotation.y=granary.angle;
  contact(island,2.65,.02,.46,1.99,.9).rotation.y=granary.angle;
  for (const [x,z,tilt,size] of [[-4.18,2.11,.19,.84],[-3.92,1.89,-.14,1],[-4.31,1.74,.13,.97],[3.35,1.55,-.11,.85],[3.53,1.35,.11,.74]]) {
    const bundle=sheaf(rng);
    island.add(bundle);
    bundle.position.set(x,.031,z);
    bundle.rotation.z=tilt;
    bundle.scale.setScalar(size);
    contact(island,x,.024,z,.46,.32);
  }
  const pollen=floatingPollen(island,rng);
  const spine=person.root.getObjectByName('carrier_spine');
  function update(s) {
    const t=s.time;
    pollen(t);
    windTime.value=t;
    water.position.x=.07*Math.sin(t*2);
    person.root.position.copy(s.actor);
    person.root.position.y=.016;
    person.root.rotation.y=s.yaw;
    person.pose(s.distance,s.load,s.walking,t);
    spine.rotation.x+=s.bend*.39;
    shade.position.set(s.actor.x,.028,s.actor.z);
  }
  return {scene,update};
}
