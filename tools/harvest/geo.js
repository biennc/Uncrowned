import * as T from 'three';

export function random(seed) {
  let s = seed >>> 0;
  return () => {
    s = (Math.imul(s, 1664525) + 1013904223) >>> 0;
    return s / 4294967296;
  };
}

export function group(parent, x = 0, y = 0, z = 0) {
  const part = new T.Group();
  parent?.add(part);
  part.position.set(x, y, z);
  return part;
}

const materials = new Map();
function material(color) {
  if (!materials.has(color)) {
    materials.set(color, new T.MeshStandardMaterial({ color, roughness: 0.92 }));
  }
  return materials.get(color);
}

export function mesh(parent, geometry, color, x = 0, y = 0, z = 0) {
  const part = new T.Mesh(geometry, color?.isMaterial ? color : material(color));
  part.position.set(x, y, z);
  part.castShadow = part.receiveShadow = true;
  parent.add(part);
  return part;
}

const cube = new T.BoxGeometry();
const sphere = new T.IcosahedronGeometry(1, 1);
const pebble = new T.DodecahedronGeometry(1);
const tubes = new Map();
export function box(parent, color, x, y, z, w, h, d) {
  const part = mesh(parent, cube, color, x, y, z);
  part.scale.set(w, h, d);
  return part;
}

export function ball(parent, color, x, y, z, rx, ry = rx, rz = rx, geo = sphere) {
  const part = mesh(parent, geo, color, x, y, z);
  part.scale.set(rx, ry, rz);
  return part;
}

export function rock(parent, color, x, y, z, rx, ry, rz) {
  return ball(parent, color, x, y, z, rx, ry, rz, pebble);
}

export function cyl(parent, color, x, y, z, top, bottom, height, n = 8) {
  const radius = Math.max(top, bottom);
  const key = [top / radius, bottom / radius, n].join('/');
  if (!tubes.has(key)) {
    const geo = new T.CylinderGeometry(top / radius, bottom / radius, 1, n).toNonIndexed();
    geo.computeVertexNormals();
    tubes.set(key, geo);
  }
  const part = mesh(parent, tubes.get(key), color, x, y, z);
  part.scale.set(radius, height, radius);
  return part;
}

const up = new T.Vector3(0, 1, 0);
export function rod(parent, color, a, b, radius, end = radius, sides = 7) {
  const v = new T.Vector3().fromArray(b).sub(new T.Vector3().fromArray(a));
  const p = cyl(parent, color, (a[0]+b[0])/2, (a[1]+b[1])/2, (a[2]+b[2])/2, end, radius, v.length(), sides);
  p.quaternion.setFromUnitVectors(up, v.normalize());
  return p;
}

export const TOP_CAP = 1;
export const BOTTOM_CAP = 2;

// Clone the primitive so pruning hidden faces leaves the cached geometry intact.
export function omitGroups(part, ...omitted) {
  const geo = part.geometry.clone();
  const indices = [];
  for (const { start, count, materialIndex } of geo.groups) {
    if (omitted.includes(materialIndex)) continue;
    for (let i = start; i < start + count; i++) {
      indices.push(geo.index ? geo.index.getX(i) : i);
    }
  }
  geo.setIndex(indices);
  geo.clearGroups();
  part.geometry = geo;
  return part;
}

// Batch small solid parts in local space. Preserve joints and material colors in GLB.
export function bake(root, name = root.name, keepJoint = () => false) {
  root.updateWorldMatrix(true, true);
  const inv = root.matrixWorld.clone().invert();
  const transform = new T.Matrix4();
  const normalMatrix = new T.Matrix3();
  const point = new T.Vector3();
  const positions = [], normals = [], colors = [], indices = [];
  const retained = [];
  function collect(node) {
    if (node !== root && keepJoint(node)) {
      retained.push(node);
      return;
    }
    if (node.isMesh) {
      const g = node.geometry;
      const { position, normal, color } = g.attributes;
      const base = positions.length / 3;
      transform.multiplyMatrices(inv, node.matrixWorld);
      normalMatrix.getNormalMatrix(transform);
      const c = node.material.color;
      for (let i = 0; i < position.count; i++) {
        point.fromBufferAttribute(position, i).applyMatrix4(transform);
        positions.push(point.x, point.y, point.z);
        point.fromBufferAttribute(normal, i).applyNormalMatrix(normalMatrix);
        normals.push(point.x, point.y, point.z);
        if (color) colors.push(color.getX(i)*c.r, color.getY(i)*c.g, color.getZ(i)*c.b);
        else colors.push(c.r, c.g, c.b);
      }
      const count = g.index ? g.index.count : position.count;
      for (let i = 0; i < count; i++) indices.push(base + (g.index ? g.index.getX(i) : i));
    }
    node.children.forEach(collect);
  }
  collect(root);
  for (const node of retained) {
    if (node.parent !== root) root.attach(node);
    if (!node.isMesh) bake(node, node.name, keepJoint);
  }
  root.clear();
  for (const node of retained) root.add(node);
  if (positions.length) {
    const geo = new T.BufferGeometry();
    geo.setAttribute('position', new T.Float32BufferAttribute(positions, 3));
    geo.setAttribute('normal', new T.Float32BufferAttribute(normals, 3));
    geo.setAttribute('color', new T.Float32BufferAttribute(colors, 3));
    geo.setIndex(indices);
    const mat = new T.MeshStandardMaterial({ vertexColors: true, roughness: 0.92 });
    const part = mesh(root, geo, mat);
    part.name = name + ' surface';
  }
  return root;
}

// A contact penumbra also grounds small props outside the sun's shadow.
const contactGeo = new T.CircleGeometry(1, 24).rotateX(-Math.PI / 2);
const contactMat = new T.ShaderMaterial({
  transparent: true, depthWrite: false,
  uniforms: { shadowTint: { value: new T.Vector4(.058,.032,.017,.44) } },
  vertexShader: `
    varying vec2 st;
    void main() {
      st = 2.0 * uv - 1.0;
      gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.);
    }`,
  fragmentShader: `
    varying vec2 st;
    uniform vec4 shadowTint;
    void main() {
      gl_FragColor = vec4(shadowTint.rgb,shadowTint.a * pow(max(1.0 - dot(st,st), 0.),2.));
      #include <colorspace_fragment>
    }`,
});
export function contact(parent, x, y, z, a, b) {
  const shadow = mesh(parent, contactGeo, contactMat, x, y, z);
  shadow.castShadow = shadow.receiveShadow = false;
  shadow.scale.set(a, 1, b);
  return shadow;
}
