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

test('game settler fits one dyed mesh with complete gait and work groups', async () => {
  const buffer = await readFile('../../assets/harvest/settler.glb');
  const report = await validateBytes(buffer);
  assert.equal(report.issues.numErrors + report.issues.numWarnings, 0, JSON.stringify(report.issues.messages));
  const { scene } = await new GLTFLoader().parseAsync(buffer.buffer.slice(buffer.byteOffset, buffer.byteOffset + buffer.byteLength), '');
  const meshes = [];
  scene.traverse(node => { if (node.isMesh) meshes.push(node); });
  assert.equal(meshes.length, 1);
  const [settler] = meshes;
  assert.equal(settler.name, 'SettlerMesh');
  assert.ok(settler.geometry.index.count / 3 <= 1120);
  assert.ok(settler.geometry.hasAttribute('color') && settler.material.vertexColors);
  const bounds = new T.Box3().setFromObject(settler, true);
  assert.ok(Math.abs(bounds.min.y) < .001 && bounds.max.y >= .75 && bounds.max.y <= .85);
  const { uv, position, color } = settler.geometry.attributes;
  const parts = new Map();
  const dyes = new Set();
  for (let i = 0; i < uv.count; i++) {
    const motion = uv.getX(i);
    if (!parts.has(motion)) parts.set(motion, []);
    parts.get(motion).push(i);
    dyes.add(uv.getY(i));
  }
  assert.deepEqual([...parts.keys()].sort(), [0, .25, .5, .75, 1, 1.25, 1.5, 1.75]);
  assert.deepEqual([...dyes].sort(), [0, 1]);
  const hand = new T.Vector3(.186, .340, .003);
  for (const tool of [1.25, 1.5]) {
    const vertices = parts.get(tool);
    assert.ok(vertices.every(i => uv.getY(i) === 0));
    const warm = vertices.filter(i => color.getX(i) > color.getZ(i) * 1.4);
    const metal = vertices.filter(i => color.getZ(i) > color.getX(i));
    assert.ok(warm.some(i => position.getZ(i) < hand.z));
    assert.ok(new Set(warm.map(i => color.getX(i))).size >= 2, 'wood handle and grip binding');
    const wrap = warm.filter(i => color.getX(i) < .16);
    const grip = new T.Box3().setFromPoints(wrap.map(i =>
      new T.Vector3().fromBufferAttribute(position, i)));
    assert.ok(grip.containsPoint(hand));
    assert.ok(grip.getSize(new T.Vector3()).x < .05, 'the bound handle fits the palm');
    assert.ok(metal.some(i => color.getY(i) > .5), 'bright cutting edge');
    assert.ok(metal.some(i => color.getY(i) < .3), 'dark metal socket');
    assert.ok(metal.every(i => position.getZ(i) > hand.z + .37));

    const blade = new T.Box3().setFromPoints(metal.map(i =>
      new T.Vector3().fromBufferAttribute(position, i)));
    const dimensions = blade.getSize(new T.Vector3());
    if (tool === 1.25) {
      assert.ok(dimensions.x > .23 && dimensions.x > dimensions.y * 2);
    } else {
      assert.ok(dimensions.y > .21 && dimensions.y > dimensions.x * 3);
      assert.ok(dimensions.z > .135, 'the axe cheek flares into a wedge');
    }
  }
  const log = parts.get(1.75);
  assert.ok(log.every(i => uv.getY(i) === 0));
  assert.ok(log.some(i => position.getY(i) < .001 && color.getX(i) < .3), 'grounded bark');
  assert.ok(log.some(i => position.getY(i) > .10 && color.getX(i) > .5), 'exposed cut surface');
});

for (const name of ['marta', 'tobin', 'rurik']) {
  test(`game mayor ${name} fits one grounded mesh with complete gait groups`, async () => {
    const buffer = await readFile(`../../assets/harvest/mayor-${name}.glb`);
    const report = await validateBytes(buffer);
    assert.equal(report.issues.numErrors + report.issues.numWarnings, 0, JSON.stringify(report.issues.messages));
    const { scene, animations } = await new GLTFLoader().parseAsync(buffer.buffer.slice(buffer.byteOffset, buffer.byteOffset + buffer.byteLength), '');
    const meshes = [];
    scene.traverse(node => { if (node.isMesh) meshes.push(node); });
    assert.equal(meshes.length, 1);
    assert.equal(animations.length, 0);
    const [mayor] = meshes;
    assert.equal(mayor.name, 'SettlerMesh');
    assert.ok(mayor.geometry.index.count / 3 <= 2300);
    assert.ok(mayor.geometry.hasAttribute('color') && mayor.material.vertexColors);

    const bounds = new T.Box3().setFromObject(mayor, true);
    assert.ok(Math.abs(bounds.min.y) < .001 && bounds.max.y >= .80 && bounds.max.y <= .94);
    assert.ok(bounds.min.x >= -.30 && bounds.max.x <= .30);
    assert.ok(bounds.min.z >= -.20 && bounds.max.z <= .22);

    const { position, uv } = mayor.geometry.attributes;
    const bottoms = new Map();
    for (let i = 0; i < uv.count; i++) {
      const part = uv.getX(i);
      const y = position.getY(i);
      assert.equal(uv.getY(i), 0);
      bottoms.set(part, Math.min(bottoms.get(part) ?? Infinity, y));
      if (part > 0) assert.equal(Math.sign(position.getX(i)), part === .25 || part === .75 ? -1 : 1);
    }
    assert.deepEqual([...bottoms.keys()].sort(), [0, .25, .5, .75, 1]);
    for (const part of [.25, .5]) assert.ok(Math.abs(bottoms.get(part)) < .001);
    for (const part of [0, .75, 1]) assert.ok(bottoms.get(part) >= .20);
  });
}
