import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { validateBytes } from 'gltf-validator';
import * as T from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { state, sample, duration, path } from './state.js';
import { createCarrier, STRIDE } from './character.js';
import { bake } from './geo.js';

test('automatic loaded journey, delivery, empty return and collection',()=>{
  const s={...state,actor:new T.Vector3()};
  assert.equal(s.running,true);
  let prev=sample({...s,time:0,actor:new T.Vector3()});
  let delivered=false, collected=false;
  for (let frame=1;frame<=1800;frame++){
    s.time=frame*duration/1800;
    sample(s);
    assert.ok(s.actor.distanceTo(prev.actor)<.013);
    assert.ok(Math.cos(s.yaw-prev.yaw)>.995);
    assert.ok(s.load>=0 && s.load<=1);
    assert.ok(Math.abs(s.load-prev.load)<.027);
    if(prev.load>s.load) {
      assert.ok(s.actor.distanceTo(path.getPointAt(1))<.001);
      delivered=true;
    }
    if(prev.load<s.load) {
      assert.ok(s.actor.distanceTo(path.getPointAt(0))<.001);
      collected=true;
    }
    prev={...s,actor:s.actor.clone()};
  }
  assert.ok(delivered && collected);
});

test('two-bone leg IK maintains foot contact through stance',()=>{
  const {root,pose}=createCarrier();
  bake(root,'Farmer',n=>n.name.startsWith('carrier_'));
  for(const [side,offset] of [['left',0],['right',.5]]){
    const shoe=root.getObjectByName('carrier_foot_'+side);
    let landing;
    for(let i=0;i<=120;i++){
      const distance=(i/200+offset)*STRIDE;
      pose(distance,1,1,0);
      root.position.z=distance;
      root.updateMatrixWorld();
      const xyz=shoe.getWorldPosition(new T.Vector3());
      if(!landing) landing=xyz;
      assert.ok(xyz.distanceTo(landing)<.0001);
      const sole=new T.Box3().setFromObject(shoe,true);
      assert.ok(Math.abs(sole.min.y)<.002);
    }
  }
});

for (const directory of ['models', '../../assets/harvest']) {
  for (const name of ['granary','rice-field','villager']) {
    const path=directory+'/'+name+'.glb';
    test('validate and reopen '+path,async()=>{
      const buf=await readFile(path);
      const report=await validateBytes(buf);
      assert.equal(report.issues.numErrors+report.issues.numWarnings,0,JSON.stringify(report.issues.messages));
      const {scene,animations}=await new GLTFLoader().parseAsync(buf.buffer.slice(buf.byteOffset,buf.byteOffset+buf.byteLength),'');
      const box=new T.Box3().setFromObject(scene,true);
      assert.ok(box.max.y>1 && Math.abs(box.min.y)<.05);
      scene.traverse(part=>{
        if(part.isMesh) assert.ok(part.geometry.hasAttribute('color') && part.material.vertexColors);
      });
      if (directory !== 'models') {
        let triangles=0;
        scene.traverse(part=>{ if(part.isMesh) triangles+=part.geometry.index.count/3; });
        const budget={'rice-field':10500,granary:6600,villager:16000};
        assert.ok(triangles<=budget[name],name+' triangle budget exceeded');
      }
      if(name!=='villager') return;
      const leg=scene.getObjectByName('carrier_thigh_left');
      const basket=scene.getObjectByName('carrier_basket');
      const load=scene.getObjectByName('carrier_rice');
      assert.equal(load.parent,basket);
      assert.deepEqual(animations.map(a=>a.name),['Walk_Loaded','Walk_Empty']);
      for(const clip of animations){
        const mixer=new T.AnimationMixer(scene);
        mixer.clipAction(clip).play();
        mixer.update(0);
        const first=leg.quaternion.clone();
        assert.equal(load.scale.x>.9,clip.name==='Walk_Loaded');
        mixer.update(clip.duration*.4);
        assert.ok(leg.quaternion.angleTo(first)>.05);
        for(const track of clip.tracks) {
          const n=track.getValueSize();
          for(let i=0;i<n;i++) assert.ok(Math.abs(track.values[i]-track.values.at(-n+i))<1e-5);
        }
        mixer.stopAllAction();
      }
    });
  }
}

test('game settler fits one dyed mesh with complete gait groups', async () => {
  const buffer = await readFile('../../assets/harvest/settler.glb');
  const report = await validateBytes(buffer);
  assert.equal(report.issues.numErrors + report.issues.numWarnings, 0, JSON.stringify(report.issues.messages));
  const { scene } = await new GLTFLoader().parseAsync(buffer.buffer.slice(buffer.byteOffset, buffer.byteOffset + buffer.byteLength), '');
  const meshes = [];
  scene.traverse(node => { if (node.isMesh) meshes.push(node); });
  assert.equal(meshes.length, 1);
  const [settler] = meshes;
  assert.equal(settler.name, 'SettlerMesh');
  assert.ok(settler.geometry.index.count / 3 <= 1200);
  assert.ok(settler.geometry.hasAttribute('color') && settler.material.vertexColors);
  const bounds = new T.Box3().setFromObject(settler, true);
  assert.ok(Math.abs(bounds.min.y) < .001 && bounds.max.y >= .75 && bounds.max.y <= .85);
  const uv = settler.geometry.getAttribute('uv');
  const parts = new Set();
  const dyes = new Set();
  for (let i = 0; i < uv.count; i++) {
    parts.add(uv.getX(i));
    dyes.add(uv.getY(i));
  }
  assert.deepEqual([...parts].sort(), [0, .25, .5, .75, 1]);
  assert.deepEqual([...dyes].sort(), [0, 1]);
});
