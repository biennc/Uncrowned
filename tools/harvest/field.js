import * as T from 'three';
import { bake, box, cyl, group, mesh, random, rock, rod } from './geo.js';

const tau = Math.PI * 2;
const width = 4.95, depth = 3.6;

// A rice blade is a folded taper. A panicle hangs from a bent stem,
// with pairs of pointed grain clusters on alternate sides of the spine.
class Rice {
  positions = [];
  colors = [];
  indices = [];
  patch(color, a, b, c, d) {
    const base = this.positions.length / 3;
    const tint = new T.Color(color);
    for (const v of (d ? [a,b,c,d] : [a,b,c])) {
      this.positions.push(...v);
      this.colors.push(tint.r,tint.g,tint.b);
    }
    this.indices.push(base, base+1, base+2);
    if (d) this.indices.push(base+2,base+3,base);
  }
  blade(origin, angle, h, lean, w, color) {
    const [x,y,z] = origin;
    const dx = Math.sin(angle), dz = Math.cos(angle);
    const point = (s,t,v) => [x+dx*s+dz*v,y+t,z+dz*s-dx*v];
    const l = point(0,0,-w*.5), r = point(0,0,w*.5);
    const a = point(lean*.32,h*.63,-w), b = point(lean*.32,h*.63,w);
    const ridge = point(lean*.25,h*.66,0), tip = point(lean,h,0);
    this.patch(color,l,r,b,a);
    this.patch(color,a,ridge,tip);
    this.patch(color,ridge,b,tip);
  }
  head(origin, angle, h, s, seed, stem) {
    const [x,y,z] = origin;
    const dx = Math.sin(angle), dz = Math.cos(angle);
    const point = (distance, height, lateral) => [
      x+s*(distance*dx+lateral*dz), y+height, z+s*(distance*dz-lateral*dx),
    ];
    const p = (t,v=0,drop=0) => point(.083+.193*t,h+s*(.18*t-.30*t*t-drop),v);
    this.patch(stem, point(0,0,-.009), point(0,0,.009),p(0,.008),p(0,-.008));
    for (let i=0; i<5; i++) {
      const t=i/5, t1=(i+1)/5;
      const side=i%2 ? -1 : 1;
      this.patch(seed,p(t,-.012),p(t,.012),p(t1,.012),p(t1,-.012));
      const start=p(t), tip=p(t+.21,side*.034,.06);
      const left=p(t+.08,side*.032-.022,.031);
      const right=p(t+.08,side*.032+.022,.031);
      const back=p(t+.05,side*.024,.001);
      this.patch(seed,start,left,tip,right);
      this.patch(seed,left,back,right,tip);
    }
  }
  finish(parent) {
    const geo = new T.BufferGeometry();
    geo.setAttribute('position',new T.Float32BufferAttribute(this.positions,3));
    geo.setAttribute('color',new T.Float32BufferAttribute(this.colors,3));
    geo.setIndex(this.indices);
    geo.computeVertexNormals();
    const mat = new T.MeshStandardMaterial({vertexColors:true,side:T.DoubleSide,roughness:.91});
    const stalks = mesh(parent,geo,mat);
    stalks.name = 'Ripe rice';
    return stalks;
  }
}

function terrace(root, rng, compact) {
  const bed = group(root);
  bed.name = 'Embankment';
  box(bed,0x71512d,0,.043,0,width,.115,depth);
  for (let j=0;j<14;j++) {
    box(bed, j%2 ? 0x95713d : 0x896638, 0,.108,(j-6.5)*.239,4.74,.047,.20);
  }
  for (let s of [-1,1]) {
    for (const [alongX,total,edge] of [[true,width,depth/2],[false,depth,width/2]]) {
      const n = Math.ceil(total/.7);
      for (let i=0;i<n;i++) {
        const d=total*((i+.5)/n-.5), span=total/n;
        const x=alongX ? d : s*edge, z=alongX ? s*edge : d;
        const peat=box(bed, i%2 ? 0x866039 : 0x916a3e, x,.071,z,alongX?span+.002:.17,.17,alongX?.17:span+.002);
        peat.rotation.y=(rng()-.5)*.04;
        box(bed, [0x99a33d,0x8c9939,0xa4a845][i%3], x,.163,z,alongX?span+.003:.175,.047,alongX?.175:span+.003);
        for(let k=0;k<(compact ? 1 : 4);k++){
          const t = (rng()-.5)*span;
          rock(bed, k%2 ? 0xb4ab48 : 0x848e30, x+(alongX?t:0),.19,z+(alongX?0:t),.074,.028,.06);
        }
      }
    }
    for (let i=0;i<7;i++) {
      const x=width*(i/6-.5);
      cyl(bed,0x815130,x,.138,s*(depth/2+.071),.051,.062,.276,7);
    }
  }
  bake(bed);
}

export function field(compact = false) {
  const root = group();
  root.name = 'Rice paddy';
  const rng = random(581);
  const rice = new Rice();
  terrace(root,rng,compact);
  const straw = [0xdcce21,0xc9a927,0xdebb2c,0xb59517,0xa49d19,0xa0ab22,0x7b9625,0x8a9b25];
  const gold = [0xffcc31,0xfdb521,0xffd545,0xffdf77,0xe99411,0xf7a011];
  // Wider leaves keep the silhouette readable when the field is only one hex.
  const cols = compact ? 16 : 20, rows = compact ? 10 : 14;
  const blades = compact ? 4 : 10, heads = compact ? 1 : 4;
  for (let j=0;j<rows;j++) {
    for (let i=0;i<cols;i++) {
      const x=(i-(cols-1)*.5)*(.235*20/cols) + (rng()-.5)*.061, z=(j-(rows-1)*.5)*(.238*14/rows)+(rng()-.5)*.057;
      const origin=[x,.115,z];
      const cut = j>=11 && i>=8 && i<16 && j+i>20;
      const h=(.81 + .14*rng() + .08*Math.cos(x*3+z))*(cut?.18:1);
      const phase=rng()*tau;
      for (let k=0;k<blades;k++) {
        const angle=phase+tau*k/blades;
        rice.blade(origin,angle,h*(.48+rng()*.43),(.1+rng()*.20)*(cut?.22:1),cut?.012:(compact?.074:.029),straw[Math.floor(rng()*straw.length)]);
      }
      if (cut) continue;
      for(let k=0;k<heads;k++) {
        const angle=phase+tau*k/heads;
        rice.head(origin, angle, h*(.82+.21*rng()),(compact?1.2:.75)+.4*rng(),gold[Math.floor(rng()*gold.length)],0xe0b53c);
      }
    }
  }
  rice.finish(root);
  return root;
}

// Stacked bundles share the same panicle geometry as the standing rice.
export function sheaf(rng) {
  const bundle=group();
  const knot=group(bundle);
  const ears=new Rice();
  for(let i=0;i<24;i++) {
    const a=tau*i/24, r=.12+.055*rng(), x=Math.cos(a)*r, z=Math.sin(a)*r;
    const straw=i%2 ? 0xdc982b : 0xf2bf42;
    rod(knot,straw,[x,0,z],[x*.56,.37,z*.56],.026,.024,5);
    const end=[x*1.14,.68+.18*rng(),z*1.14];
    rod(knot,straw,[x*.56,.37,z*.56],end,.025,.017,5);
    ears.head(end,Math.PI/2-a,.08,.67,i%3 ? 0xfbc43b : 0xffdc66,straw);
  }
  for (let j=0;j<3;j++) cyl(knot, j===1?0x724026:0x9f5a31,0,.34+j*.029,0,.131,.132,.026,12);
  bake(knot,'Bound straw');
  ears.finish(bundle);
  return bundle;
}

// Wind affects tips only. Share the displacement with the depth pass so the
// shadows follow the stalks. The exported model remains standard glTF.
export function wind(stalks, time) {
  function bend(shader) {
    shader.uniforms.breezeTime = time;
    shader.vertexShader = 'uniform float breezeTime;\n' + shader.vertexShader.replace(
      '#include <begin_vertex>', `
        #include <begin_vertex>
        float height = max(0.,position.y - .15);
        float wind = sin(2.9 * position.x + 1.8 * position.z - 2.25 * breezeTime);
        transformed.x += .072 * height * height * wind;
        transformed.z += .042 * height * height * cos(position.z * 2. - breezeTime);
      `);
  }
  stalks.material.onBeforeCompile = bend;
  stalks.customDepthMaterial = new T.MeshDepthMaterial({ depthPacking: T.RGBADepthPacking });
  stalks.customDepthMaterial.onBeforeCompile = bend;
}
