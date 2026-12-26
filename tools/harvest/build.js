import { readFile, writeFile, mkdir } from 'node:fs/promises';
import { build } from 'esbuild';
import * as T from 'three';
import { GLTFExporter } from 'three/addons/exporters/GLTFExporter.js';
import { mergeVertices } from 'three/addons/utils/BufferGeometryUtils.js';
import { STRIDE } from './character.js';
import { models } from './world.js';
import { createSettler } from './settler.js';
import { createMayor } from './mayor.js';

// GLTFExporter uses the browser FileReader API to join binary Blob chunks.
globalThis.FileReader = class {
  async readAsArrayBuffer(blob) {
    this.result=await blob.arrayBuffer();
    this.onloadend();
  }
};

async function bundle() {
  const license=await readFile('node_modules/three/LICENSE','utf8');
  const {outputFiles}=await build({
    entryPoints:['main.js'],outfile:'harvest.bundle.js',bundle:true,minify:true,
    format:'iife',target:'es2021',legalComments:'none',write:false,
    banner:{js:'/*!\n'+license+'*/'},
  });
  // Three.js embeds GLSL as multiline strings with whitespace-only lines.
  await writeFile('harvest.bundle.js',outputFiles[0].text.replace(/[ \t]+$/gm,''));
}

// Bake in-place motion to ordinary node tracks. No simulation code is needed
// in the engine. Track the load even when constant to handle clip changes.
function walkingClip(person,load,speed,name) {
  const frames=40;
  const duration=STRIDE/speed;
  const times=[], channels=[];
  person.root.traverse(node=>{
    if (node.isGroup && node.name.startsWith('carrier_')) {
      for (const property of ['position','quaternion','scale']) {
        channels.push({node,property,values:[]});
      }
    }
  });
  for(let i=0;i<=frames;i++){
    times.push(i/frames*duration);
    person.pose(i/frames*STRIDE,load,1,times[i]);
    for (const {node,property,values} of channels) values.push(...node[property].toArray());
  }
  const tracks=[];
  for(const {node,property,values} of channels) {
    const rotation=property==='quaternion';
    const size=rotation?4:3;
    const keep=node.name==='carrier_rice' && property==='scale';
    if(!keep && !values.some((v,i)=>Math.abs(v-values[i%size])>1e-6)) continue;
    const Track=rotation?T.QuaternionKeyframeTrack:T.VectorKeyframeTrack;
    tracks.push(new Track(node.name+'.'+property,times,values));
  }
  return new T.AnimationClip(name,duration,tracks);
}

async function save(file,root,animations=[]) {
  root.traverse(node=>{
    if(!node.isMesh) return;
    // Weld redundant faces/vertices for transport, preserving hard edges.
    const geo=mergeVertices(node.geometry,.000001);
    const color=geo.getAttribute('color');
    const data=Uint8Array.from(color.array,value=>Math.round(255*T.MathUtils.clamp(value,0,1)));
    geo.setAttribute('color',new T.Uint8BufferAttribute(data,3,true));
    node.geometry=geo;
  });
  const buffer=await new GLTFExporter().parseAsync(root,{binary:true,trs:true,animations});
  await writeFile(directory+'/'+file,Buffer.from(buffer));
  console.log(file, Math.round(buffer.byteLength/1024)+' KiB', animations.map(c=>c.name).join(' '));
}

const game = process.argv.includes('--game');
const directory = game ? '../../assets/harvest' : 'models';
if (!game) await bundle();
await mkdir(directory,{recursive:true});
const {paddy,store,person}=models(game);
const clips=[
  walkingClip(person,1,.77,'Walk_Loaded'),
  walkingClip(person,0,1.1,'Walk_Empty'),
];
person.pose(0,1,0,0);
await save('rice-field.glb',paddy);
await save('granary.glb',store);
await save('villager.glb',person.root,clips);
if (game) {
  await save('settler.glb',createSettler());
  for (const name of ['marta', 'tobin', 'rurik']) {
    await save(`mayor-${name}.glb`, createMayor(name));
  }
}
