import * as T from 'three';
import { bake, box, group, mesh, random, rock, rod, cyl } from './geo.js';
import { path } from './state.js';

const north = [[-6.91,2.36],[-5.94,2.49],[-4.9,2.81],[-3.65,2.99],[-2.5,3.21],[-1.8,3.43],[-.64,3.52],[.1,3.46],[.9,3.52],[1.98,3.32],[3.14,3.18],[4.28,2.83],[5.26,2.82],[6.02,2.53],[6.86,2.12]];
const south = north.map(([x,z],i)=>[x,z+.74+.089*Math.sin(i*2.7)]);
south[0]=[-6.48,3.15];
south[south.length-1]=[6.58,2.77];
const rear = [[6.99,1.24],[7.08,-.65],[6.83,-2.38],[6.03,-3.58],[5.02,-4.12],[3.43,-4.46],[1.37,-4.51],[-.56,-4.69],[-2.38,-4.56],[-4.25,-4.4],[-5.39,-4.14],[-6.56,-3.29],[-7.03,-1.98],[-7.16,.13],[-7.08,1.65]];
const front = [[-5.83,3.83],[-4.73,4.29],[-3,4.77],[-1.46,4.92],[.4,5.04],[1.84,4.92],[3.42,4.53],[4.7,4.24],[5.71,3.82],[6.23,3.42]];
const stones = [0x93897b,0xb5a68e,0xc2b298,0x77766b,0xad9480];

function polygon(parent, ring, y, color) {
  const geometry = new T.BufferGeometry();
  const points = ring.map(([x,z])=>new T.Vector2(x,-z));
  const triangles = T.ShapeUtils.triangulateShape(points,[]);
  geometry.setAttribute('position',new T.Float32BufferAttribute(ring.flatMap(([x,z])=>[x,y,z]),3));
  geometry.setIndex(triangles.flat());
  geometry.computeVertexNormals();
  return mesh(parent,geometry,color);
}

// Connect two matching polygon contours, including each bevel of the cutaway.
function layer(parent, low, high, y0, y1, colors) {
  const p = [], c = [];
  for (let i=0;i<low.length;i++) {
    const j=(i+1)%low.length;
    const color=new T.Color(colors[(i*13+Math.floor(i/3))%colors.length]);
    for(const [a,y] of [[low[i],y0],[low[j],y0],[high[i],y1],[high[i],y1],[low[j],y0],[high[j],y1]]) {
      p.push(a[0],y,a[1]);
      c.push(color.r,color.g,color.b);
    }
  }
  const geo = new T.BufferGeometry();
  geo.setAttribute('position',new T.Float32BufferAttribute(p,3));
  geo.setAttribute('color',new T.Float32BufferAttribute(c,3));
  geo.computeVertexNormals();
  return mesh(parent,geo,new T.MeshStandardMaterial({vertexColors:true}));
}

function scale(ring,f,z0=0) {
  return ring.map(([x,z])=>[x*f,z0+(z-z0)*f]);
}
function turf(parent,ring,z0) {
  const top = scale(ring,.992,z0), lip = scale(ring,1.003,z0);
  layer(parent,ring,lip,-.26,-.124,[0x905a32,0x965c3b,0xa3683f,0x815333]);
  layer(parent,lip,lip,-.124,-.052,[0x657c31,0x698635,0x718934]);
  layer(parent,lip,top,-.052,0,[0x99af44,0x97aa41,0x8da039,0x8eaa44]);
  polygon(parent,top,0,0x91a747);
}
function island(parent) {
  const rim = [north[0],south[0],...front,south.at(-1),north.at(-1),...rear];
  const cut = scale(rim, .978), base = scale(rim,.94);
  // Rim goes from left to right along the near edge. Top normals point up.
  layer(parent,base,cut,-1.04,-.89,[0x493630,0x624030,0x533932]);
  layer(parent,cut,rim,-.89,-.52,[0x7e4c32,0x885b3a,0x855238,0x805336,0x694230]);
  layer(parent,rim,rim,-.52,-.245,[0xa36c48,0xa46744,0xa9744c,0x925933]);
  polygon(parent,rim,-.245,0x866034);
  polygon(parent,base,-1.04,0x50392d).geometry.setIndex(
    T.ShapeUtils.triangulateShape(base.map(([x,z])=>new T.Vector2(x,z)),[]).flat()
  ).computeVertexNormals();
  turf(parent,[...north,...rear],-.3);
  turf(parent,[...south.slice().reverse(),...front],4.26);
}

function stream(parent,rng) {
  const ribbon=[...south,...north.slice().reverse()];
  layer(parent, ribbon, ribbon, -.25,-.129,[0x217579]);
  polygon(parent,ribbon,-.129,0x39acaf);
  // Inset turquoise shallows follow the bank, with lighter facets at bends.
  const inner=(a,b,k)=>a.map(([x,z],i)=>[x+(b[i][0]-x)*k,z+(b[i][1]-z)*k]);
  polygon(parent, [...inner(south,north,.18),...inner(north,south,.16).reverse()],-.125,0x359da6);
  const ripples = group(parent);
  for (let i=0; i<north.length-1; i++) {
    for (let k=0; k<12; k++) {
      const t=rng();
      const u=rng();
      const sample=(bank,axis)=>bank[i][axis]*(1-t)+bank[i+1][axis]*t;
      const x=sample(north,0)*(1-u)+sample(south,0)*u;
      const z=sample(north,1)*(1-u)+sample(south,1)*u;
      if(k<6) {
        const b = box(ripples,k%2 ? 0x9ce3d6 : 0x62c9c8,x,-.113+rng()*.003,z,.045+.22*rng(),.006,.009+.018*rng());
        b.rotation.y=Math.sign(x)*.17;
      } else {
        const edge=k%2?north:south, s=.04+.16*rng()**2;
        rock(parent,stones[Math.floor(rng()*stones.length)],sample(edge,0),-.07,sample(edge,1),s*1.47,s,s).rotation.y=rng()*6;
      }
    }
  }
  return ripples;
}

function footpath(parent,rng) {
  const left=[],right=[];
  for(let i=0;i<=26;i++) {
    const f=i/26, p=path.getPointAt(f), t=path.getTangentAt(f);
    const w=.49+.13*rng()+.38*f**5;
    left.push([p.x+t.z*w,p.z-t.x*w]);
    right.push([p.x-t.z*w,p.z+t.x*w]);
    for(let j=0;j<8;j++) {
      const b=(rng()*2-1)*w*1.32;
      const x=p.x-t.z*b+(rng()-.5)*.25, z=p.z+t.x*b+(rng()-.5)*.19;
      rock(parent,j%2?0xcea368:0xd9ac74,x,.012,z,.04+.093*rng(),.008,.034+.03*rng()).rotation.y=rng()*1.1;
      if(Math.abs(b)>.43 && j%2===1) rock(parent,stones[j%5],x,.018,z,.058,.038,.042);
    }
  }
  polygon(parent,[...left,[2.46,.59],[3.12,1.16],...right.reverse(),[-3.96,2.55],[-4.4,2.16],[-4.3,1.51],[-3.87,1.44]],.009,0xd5a56a);
  const yard = cyl(parent,0xc8965c,3.3,.002,-.25,1,1,.011,13);
  yard.scale.set(2.61,.011,2.39);
  for(let i=0;i<110;i++){
    const x=1.5+rng()*4, z=rng()*2;
    rock(parent,i%2?0xd8a773:0xb48551,x,.009,z,.05+.095*rng(),.008,.047).rotation.y=4*rng();
  }
}

function sedge(parent,x,z,rng) {
  for(let i=0;i<9;i++){
    const x0=x+(rng()-.5)*.18, z0=z+(rng()-.5)*.12;
    const h=.18+rng()*.29;
    const t = [x0+(rng()-.5)*.23,h,z0+(rng()-.5)*.22];
    rod(parent,i%2?0x648134:0x839333,[x0,-.12,z0],t,.03,.002,4);
    if(i===3 || i===7){
      rod(parent,0x658240,[x0,-.11,z0],[x0,h+.16,z0],.012,.009,4);
      cyl(parent,0x9b5328,x0,h+.089,z0,.031,.03,.135,6);
    }
  }
}
export function ground(root) {
  const earth=group(root), rng=random(743);
  island(earth);
  const flow=stream(earth,rng);
  root.attach(flow);
  bake(flow,'Current');
  footpath(earth,rng);
  for (const bank of [north,south]) {
    for (const i of [1,3,5,8,11,13]) {
      const [x,z]=bank[i];
      if (rng()>.26) sedge(earth,x,z,rng);
    }
  }
  for (const [x,z] of [[-4.14,3.29],[3.9,3.3],[4.31,3.14],[-4.79,3.11],[.63,3.87]]) {
    for(let i=0;i<3;i++) {
      const dx=i*.14, dz=.109*Math.cos(3*i);
      cyl(earth,0x779631,x+dx,-.10+i*.006,z+dz,.095,.096,.013,9);
    }
    rock(earth,0xf8e3a1,x,-.052,z+.11,.089,.053,.086);
  }
  bake(earth,'Island');
  return flow;
}
