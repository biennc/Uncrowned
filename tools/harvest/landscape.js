import * as T from 'three';
import { bake, box, contact, cyl, group, mesh, random, rock, rod } from './geo.js';

const tau = Math.PI * 2;
const twig = 0x79452e;
const leaves = [
  [0xa94223,0xc05422,0xdb6827,0xf48a25,0xffaa31,0xffc24b],
  [0x315d45,0x407346,0x568630,0x8caa31,0xb1c942,0xc7d94e],
  [0x873c28,0x9c3125,0xcc4424,0xe76326,0xf28b36,0xffa435],
];

function maple(parent, rng, palette) {
  const bark = 0x6d3d2a;
  rod(parent,bark,[0,-.03,0],[.13,1.34,0],.185,.112);
  rod(parent,bark,[.13,1.3,0],[-.1,2.25,0],.113,.072);
  for (let i=0;i<5;i++) {
    const angle = tau*i/5;
    const x=Math.sin(angle), z=Math.cos(angle);
    rod(parent,bark,[.04,.39,0],[.4*x,.008,.4*z],.103,.048,5);
    const height = 1.49 + i*.143;
    rod(parent,bark,[.1,1.01+i*.189,0],[x*.69,height,z*.69],.089,.041);
    rod(parent,twig,[x*.69,height,z*.69],[x*.76,height+.42,z*.76],.052,.027);
  }
  const cluster = (x,y,z,r,index) => {
    const branch = group(parent,x,y,z);
    rock(branch,palette[index],0,0,0,r,r*.83,r*.9).rotation.set(.1,rng()*6,.2);
    for(let i=0;i<11;i++){
      const a=i*2.399, extent=r*(.54+rng()*.23);
      const s=(.30+.36*rng())*r;
      const h=.10+.72*rng();
      const color=palette[Math.min(index+Math.floor(h*2.7),5)];
      rock(branch,color,Math.sin(a)*extent,h*r*.6,Math.cos(a)*extent,s,s*.91,s).rotation.set(rng(),rng(),rng());
    }
  };
  for(let i=0;i<5;i++) {
    const a=tau*i/5;
    cluster(Math.sin(a)*.79,1.9+i*.14,Math.cos(a)*.79,.61+.1*rng(),i<2?1:2);
  }
  cluster(-.14,2.91,-.12,.96,3);
}

// The irregular skirt of each bough casts a jagged shadow on the layer below.
function spruce(parent,rng,shade) {
  rod(parent,twig,[0,0,0],[0,2.54,0],.13,.045);
  const colors=shade ? [0x204b42,0x275e4e,0x397458,0x56915d] : [0x285343,0x367654,0x559050,0x74a34c];
  for(let i=0;i<4;i++){
    const geo=new T.ConeGeometry(.91-.15*i,1.44-.078*i,14,1,true);
    const pos=geo.attributes.position;
    for(let v=0;v<pos.count;v++) {
      if(pos.getY(v)>0) continue;
      const cut=v%2?.09:-.10;
      pos.setY(v,pos.getY(v)+cut+(v%14===0?0:rng()*.13));
    }
    const flat=geo.toNonIndexed();
    flat.computeVertexNormals();
    const part=mesh(parent,flat,colors[i],0,1.28+.53*i,0);
    part.rotation.y=rng()*3;
    cyl(parent,colors[i],0,.65+.57*i,0,.79-.14*i,.03,.29,8);
  }
}

function fence(parent,x1,z1,x2,z2,sections) {
  const line=group(parent,x1,0,z1);
  line.rotation.y=Math.atan2(z1-z2,x2-x1);
  const sep=Math.hypot(x1-x2,z1-z2)/sections;
  for(let i=0;i<=sections;i++){
    const x=i*sep;
    const stake=group(line,x,0,0);
    stake.rotation.z=.046*Math.cos(i*2);
    box(stake,0x8d532c,0,.32,0,.108,.66,.106);
    cyl(stake,0xcd8a4b,0,.696,0,.047,.075,.092,4).rotation.y=Math.PI/4;
    if(i===sections) continue;
    for(let h of [.236,.491]) {
      const plank=box(line,h>.4?0xb5783d:0xa36437,x+sep*.5,h,-.025,sep,.098,.067);
      plank.rotation.z=.04*Math.sin(i*8+h);
      rock(line,0x543e30,x,h,.06,.017,.017,.01);
    }
  }
}

function barrel(parent,x,z,h) {
  const g=group(parent,x,0,z);
  g.scale.setScalar(h);
  const oak=[0x91542b,0xa46636,0x875029,0xae7540];
  cyl(g,0x653a23,0,.4,0,.307,.307,.77,12);
  for(let i=0;i<12;i++){
    const a=tau*i/12;
    const plank=group(g);
    plank.rotation.y=a;
    for(const side of [-1,1]){
      box(plank,oak[i%4],0,.4+side*.19,.31,.165,.399,.04).rotation.x=-side*.116;
    }
  }
  for(const y of [.087,.29,.62,.743]) {
    const r=.38-Math.abs(.4-y)*.112;
    cyl(g,0x433c35,0,y,0,r,r,.048,12).rotation.y=Math.PI/12;
  }
  cyl(g,0xbd854e,0,.789,0,.283,.283,.019,12);
  for(let i=-2;i<=2;i++) box(g,0x754323,0,.8,i*.106,2*Math.sqrt(.078-i*i*.011),.008,.011);
  cyl(g,0x8a5633,.11,.807,.16,.038,.038,.023,7);
}
function wheel(parent,x,z) {
  const hub=group(parent,x,.49,z);
  hub.rotation.set(-.26,.41,0);
  for(let i=0;i<12;i++){
    const point=a=>[.47*Math.sin(a),.47*Math.cos(a),0];
    const a=tau*i/12;
    rod(hub,0x6f3e21,point(a),point(a+tau/12),.056,.056,6);
    rod(hub,0xae6935,[0,0,0],point(a),.029,.021,5);
  }
  rod(hub,0x63371e,[0,0,-.07],[0,0,.096],.106);
  rod(hub,0x887668,[0,0,.09],[0,0,.115],.066);
}

function meadow(parent,rng) {
  const grass = [0xbcd144,0x63903b,0xabc539,0x6c9432,0xc5cb44];
  for(let i=0;i<700;i++) {
    const x=(rng()-.5)*13.4;
    const z=-4.2+8.96*rng();
    if((x/7)**2 + ((z-.03)/4.95)**2 > .98) continue;
    if(z>2.36+.182*(6.9-Math.abs(x)) && z<3.44+.172*(6.9-Math.abs(x))) continue;
    if(x<-.56 && x>-6 && z>-2.54 && z<1.43) continue;
    if(Math.abs(x)<4.68 && z>1.39 && z<3.13) continue;
    if(x>.92 && x<5.68 && z>-3.39 && z<1.21) continue;
    if(x>1 && x<3.41 && z>=1.1 && z<2.44) continue;
    const height=.055+rng()**2*.206;
    if(i%3===0) rock(parent,grass[i%5],x,.001,z,.24,.016,.13);
    for(let k=0;k<5;k++){
      const angle=k*2.42;
      const dx=Math.sin(angle)*height, dz=Math.cos(angle)*height;
      rod(parent,grass[(i+k)%5],[x+dx*.19,-.006,z+dz*.19],[x+dx*.76,height*(.55+rng()*.56),z+dz*.76],.025,.001,3);
    }
    if(i%4===0){
      const h=height+.115;
      rod(parent,0x567729,[x,0,z],[x,h,z],.011,.007,4);
      const color=[0xfff1cb,0xffdb5a,0xff8542,0xf35429,0xffeed4][i%5];
      for(let j=0;j<4;j++) {
        const a=j*tau*.25;
        rock(parent,color,x+Math.sin(a)*.039,h,z+Math.cos(a)*.039,.039,.028,.034);
      }
      rock(parent,0xf3a521,x,h+.018,z,.031,.032,.031);
    }
  }
}
function hedge(parent,x,z,r,rng) {
  for(let i=0;i<11;i++){
    const a=i*2.4;
    const s=r*(.38+.26*rng());
    const h=i===0?.6:rng()*.43;
    const radius=i===0?0:r*.67;
    const color=h<.2?0x477433:(h<.37?0x739334:0x97b132);
    rock(parent,color,x+Math.cos(a)*radius,r*h,z+Math.sin(a)*radius,s,s,s*.91).rotation.y=a;
  }
}

export function landscape(parent) {
  const g=group(parent), rng=random(61097);
  const trees=[
    [-5.3,-3.04,1.14,0],[-6.26,-1.76,.77,4],[-3.82,-3.49,.81,4],
    [-2.81,-3.3,.64,3],[-1.14,-3.78,.91,1],[.48,-3.41,.75,3],
    [4.9,-3.17,.89,3],[5.98,-2.14,.74,4],[6.04,-.4,.73,2],
  ];
  for (const [x,z,scale,index] of trees) {
    const tree=group(g,x,0,z);
    tree.scale.setScalar(scale);
    if(index<3) maple(tree,rng,leaves[index]);
    else spruce(tree,rng,index===4);
    contact(parent,x,.018,z,scale*1.64,scale*1.35);
  }
  for (const [x,z,r] of [[-6.32,.18,.45],[-6.19,.94,.4],[-5.97,-2.8,.74],
    [-2.46,-3.29,.7],[-.76,-2.82,.48],[.64,-2.96,.55],[1.41,-3.2,.55],
    [5.79,1.44,.63],[6.26,.68,.4],[4.28,2.28,.27],[-4.56,3.83,.21],[2.64,4.22,.23]]) {
    hedge(g,x,z,r,rng);
    contact(parent,x,.015,z,r*1.68,r*1.28);
  }
  fence(g,-5.97,1.88,-5.97,-2.56,4);
  fence(g,-5.97,-2.56,-.66,-2.56,5);
  fence(g,-5.97,1.67,-4.44,1.67,2);
  fence(g,-.38,-2.66,-.38,1.17,4);
  fence(g,3.83,2.05,5.69,1.71,2);
  barrel(g,4.34,1.14,.85);
  barrel(g,4.85,.88,1.04);
  barrel(g,4.98,1.48,.68);
  wheel(g,3.81,1.21);
  contact(parent,4.53,.03,1.29,1.23,.66);
  meadow(g,rng);
  for (let i=0;i<35;i++){
    const x=rng()*10-5, z=-3.75+rng()*.8;
    rock(g,i%2 ? 0x817765 : 0x938577,x,.062,z,.13+rng()*.29,.11+rng()*.26,.26).rotation.y=rng()*5;
  }
  bake(g,'Woodland');
}
