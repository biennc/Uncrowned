import * as T from 'three';
import { group, box, ball, rod, cyl } from './geo.js';

const plaster = 0xe4bd83;
const timber = 0x70452f;
const beamEdge = 0x8f5e3d;
const darkWood = 0x48302a;
const iron = 0x383638;
const shingles = [0x943d34, 0xa74938, 0xb7543e, 0x9e4237, 0xbf6148];
const stones = [0x8c8073, 0xa39380, 0x766c63, 0x9b8a76];
const boards = [0x875234, 0xa2673f, 0x925a38, 0x9b603c];
const wallWidth = 3.56;
const halfDepth = 1.35;
const sillHeight = 0.54;
const eaves = 2.91;
const roofRidge = 4.39;
const roofAngle = Math.atan2(roofRidge - eaves, 2);

function beam(parent, ax, ay, bx, by, width, color = timber) {
  const length = Math.hypot(bx - ax, by - ay);
  const piece = box(parent, color, (ax + bx) / 2, (ay + by) / 2, 0, length, width, 0.135);
  piece.rotation.z = Math.atan2(by - ay, bx - ax);
}

function footing(root) {
  box(root, 0x70645a, 0, sillHeight / 2, 0, wallWidth, sillHeight, halfDepth * 2);
  for (const side of [-1, 1]) {
    for (let row = 0; row < 2; row++) {
      const y = 0.135 + row * 0.255;
      for (let column = 0; column < 7; column++) {
        const x = (column - 3) * 0.495 + (row - 0.5) * 0.08;
        box(root, stones[(column + 2 * row) % stones.length], x, y, side * halfDepth, 0.474, 0.23, 0.08);
      }
      for (let column = 0; column < 5; column++) {
        const z = (column - 2) * 0.51 + (0.5 - row) * 0.08;
        box(root, stones[(column + row + 2) % stones.length], side * wallWidth / 2, y, z, 0.08, 0.23, 0.488);
      }
    }
  }
}

function shutter(parent, x, y, w, h) {
  box(parent, darkWood, x, y, 0.077, w, h, 0.065);
  for (const side of [-1, 1]) {
    const panelX = x + side * w * 0.23;
    box(parent, boards[side + 1], panelX, y, 0.12, w * 0.42, h * 0.82, 0.056);
    for (const offset of [-0.23, 0.23]) {
      box(parent, timber, panelX, y + h * offset, 0.157, w * 0.45, 0.047, 0.033);
    }
    box(parent, timber, x + side * w / 2, y, 0.128, 0.079, h + 0.08, 0.11);
  }
  box(parent, timber, x, y + h / 2, 0.13, w + 0.14, 0.095, 0.13);
  box(parent, beamEdge, x, y - h / 2, 0.148, w + 0.18, 0.091, 0.17);
}

function doorway(front) {
  const doorWidth = 1.28;
  const doorHeight = 1.87;
  const center = sillHeight + doorHeight / 2;
  box(front, darkWood, 0, center, 0.066, doorWidth + 0.11, doorHeight, 0.11);
  for (let plank = 0; plank < 8; plank++) {
    const x = (plank - 3.5) * 0.16;
    box(front, boards[(plank * 3) % boards.length], x, center, 0.138, 0.151, doorHeight - 0.035, 0.064);
  }
  for (const side of [-1, 1]) {
    box(front, timber, side * 0.707, center, 0.132, 0.155, doorHeight + 0.13, 0.19);
    for (const y of [0.91, 2.02]) {
      box(front, iron, side * 0.455, y, 0.183, 0.36, 0.066, 0.033);
      ball(front, 0x70636a, side * 0.34, y, 0.206, 0.022, 0.022, 0.012);
    }
    const ring = new T.Mesh(
      new T.TorusGeometry(0.051, 0.012, 6, 12),
      new T.MeshStandardMaterial({ color: iron, roughness: 0.8 }),
    );
    ring.position.set(side * 0.119, 1.446, 0.201);
    front.add(ring);
    ball(front, iron, side * 0.119, 1.502, 0.189, 0.025, 0.024, 0.016);
  }
  box(front, beamEdge, 0, 2.47, 0.136, 1.64, 0.15, 0.19);
  box(front, 0xb2a085, 0, sillHeight - 0.021, 0.151, 1.52, 0.09, 0.24);
}

function endWall(root, side) {
  const end = group(root, 0, 0, side * halfDepth);
  end.rotation.y = side > 0 ? 0 : Math.PI;
  box(end, timber, 0, sillHeight + 0.055, 0.029, wallWidth + 0.12, 0.15, 0.15);
  box(end, timber, 0, eaves, 0.028, wallWidth + 0.14, 0.2, 0.18);
  for (const sign of [-1, 1]) {
    box(end, timber, sign * 1.72, 1.75, 0.032, 0.185, 2.32, 0.17);
    beam(end, sign * 1.68, 2.8, sign * 1.1, 2.28, 0.132, beamEdge);
    beam(end, sign * 1.67, 0.62, sign * 0.81, 1.46, 0.128);
  }
  if (side > 0) {
    doorway(end);
  } else {
    box(end, timber, 0, 1.7, 0.041, 0.165, 2.24, 0.16);
    shutter(end, -0.95, 1.72, 0.48, 0.52);
    shutter(end, 0.95, 1.72, 0.48, 0.52);
  }
  return end;
}

function sideWall(root, side) {
  const face = group(root, side * wallWidth / 2, 0, 0);
  face.rotation.y = side * Math.PI / 2;
  box(face, timber, 0, sillHeight + 0.055, 0.033, halfDepth * 2, 0.15, 0.16);
  box(face, timber, 0, eaves, 0.033, halfDepth * 2, 0.2, 0.17);
  for (const x of [-1.3, -0.47, 0.47, 1.3]) {
    box(face, timber, x, 1.73, 0.029, 0.145, 2.35, 0.15);
  }
  for (const sign of [-1, 1]) {
    beam(face, sign * 1.23, 0.64, sign * 0.51, 1.39, 0.12, beamEdge);
    beam(face, sign * 1.23, 2.8, sign * 0.51, 2.14, 0.12, beamEdge);
  }
  shutter(face, 0, 1.87, 0.5, 0.6);
}

function gables(root, front, back) {
  const triangle = new T.Shape();
  triangle.moveTo(-wallWidth / 2, eaves - 0.04);
  triangle.lineTo(wallWidth / 2, eaves - 0.04);
  triangle.lineTo(0, roofRidge - 0.1);
  triangle.closePath();
  const inset = new T.Mesh(
    new T.ExtrudeGeometry(triangle, { depth: halfDepth * 2, bevelEnabled: false }),
    new T.MeshStandardMaterial({ color: plaster, roughness: 1 }),
  );
  inset.position.z = -halfDepth;
  inset.castShadow = true;
  inset.receiveShadow = true;
  root.add(inset);
  for (const end of [front, back]) {
    box(end, timber, 0, 3.59, 0.039, 0.142, 1.25, 0.16);
    for (const side of [-1, 1]) {
      beam(end, side * 1.7, 2.98, 0, 4.27, 0.15);
      beam(end, side * 0.97, 3.01, side * 0.25, 3.66, 0.12, beamEdge);
    }
    box(end, darkWood, 0, 3.47, 0.139, 0.59, 0.42, 0.09);
    for (let slat = 0; slat < 4; slat++) {
      box(end, boards[slat], 0, 3.328 + slat * 0.092, 0.2, 0.52, 0.047, 0.055);
    }
    for (const y of [3.25, 3.69]) {
      box(end, timber, 0, y, 0.191, 0.68, 0.078, 0.115);
    }
  }
}

function roof(root) {
  const run = (2 - 0.032) / Math.cos(roofAngle);
  for (const side of [-1, 1]) {
    const slope = group(root, 0, roofRidge, 0);
    slope.rotation.z = -side * roofAngle;
    box(slope, 0x673832, side * run / 2, -0.067, 0, run, 0.125, 2.965);
    box(slope, timber, side * (run - 0.075), -0.109, 0, 0.15, 0.18, 2.973);
    for (const end of [-1, 1]) {
      box(slope, beamEdge, side * run / 2, -0.055, end * 1.459, run, 0.13, 0.082);
    }
    const courses = 8;
    const pitch = run / courses;
    for (let course = 0; course < courses; course++) {
      const near = Math.max(0, course * pitch - 0.077);
      const far = Math.min(run, (course + 1) * pitch + 0.008);
      const tileHeight = 0.052 + (courses - 1 - course) * 0.011;
      // Half-width end shingles stagger the seams on alternate courses.
      const stagger = (course % 2) * 0.185;
      for (let column = 0; column <= 8; column++) {
        const lo = Math.max(-1.5, -1.5 + column * 0.375 - stagger);
        const hi = Math.min(1.5, -1.5 + (column + 1) * 0.375 - stagger);
        if (hi - lo <= 0.02) continue;
        const color = shingles[(column * 7 + course * 3 + (side > 0 ? 2 : 0)) % shingles.length];
        box(slope, color, side * (near + far) / 2, tileHeight / 2, (lo + hi) / 2, far - near, tileHeight, hi - lo - 0.013);
      }
    }
  }
  for (let section = 0; section < 8; section++) {
    const z = (section - 3.5) * 0.374;
    const cap = cyl(root, shingles[(section * 2 + 1) % shingles.length], 0, 4.39, z, 0.106, 0.11, 0.382, 10);
    cap.rotation.x = Math.PI / 2;
  }
}

function granaryMark(front) {
  const crest = group(front, 0, 2.81, .213);
  rod(crest, darkWood, [0,0,-.1],[0,0,.017],.348,.348,12);
  rod(crest, 0xe7ac4f, [0,0,.014],[0,0,.041],.312,.312,12);
  rod(crest, 0x205856, [0,0,.038],[0,0,.06],.282,.282,12);
  rod(crest, 0xffcd67, [0,-.2,.066],[0,.16,.066],.014);
  for (const sign of [-1,1]) {
    for (let i=0;i<3;i++) {
      const grain=ball(crest, 0xffcf65, sign*.061, -.096+i*.092, .074, .034,.083,.023);
      grain.rotation.z=-sign*.79;
    }
    const hook = group(front,sign*1.14,1.77,.19);
    box(hook,iron,0,.222,0,.041,.05,.32);
    rod(hook,iron,[0,.11,.13],[0,.23,.13],.023);
    cyl(hook,iron,0,.096,.13,.044,.134,.108,4).rotation.y=Math.PI/4;
    box(hook,0xffc25c,0,-.07,.13,.142,.234,.136);
    for (const a of [-1,1]) {
      box(hook,iron,a*.079,-.07,.201,.014,.24,.014);
      box(hook,iron,0,-.07+a*.116,.13,.197,.033,.186);
    }
  }
  ball(crest,0xffdf7c,0,.169,.078,.031,.063,.018);
}

function entry(root) {
  for (let step = 0; step < 3; step++) {
    const top = 0.18 * (step + 1);
    const frontEdge = 2.2 - step * 0.24;
    const backEdge = halfDepth - 0.015;
    const width = 1.73 - step * 0.09;
    box(root, stones[step], 0, top / 2, (frontEdge + backEdge) / 2, width, top, frontEdge - backEdge);
    rod(root, 0xaf9d85, [-width / 2 + 0.075, top - 0.024, frontEdge - 0.024], [width / 2 - 0.075, top - 0.024, frontEdge - 0.024], 0.021);
  }
}

function sack(root, x, z, size, turn, canvas) {
  const bag = group(root, x, 0, z);
  bag.rotation.y = turn;
  ball(bag, canvas, 0, size * 0.27, 0, size * 0.33, size * 0.27, size * 0.275);
  const neck = cyl(bag, canvas, size * 0.047, size * 0.545, 0, size * 0.107, size * 0.079, size * 0.13, 7);
  neck.rotation.z = -0.18;
  cyl(bag, 0x866546, size * 0.043, size * 0.521, 0, size * 0.096, size * 0.092, size * 0.033, 8);
  rod(bag, 0x866546, [size * 0.063, size * 0.518, size * 0.074], [size * 0.169, size * 0.446, size * 0.114], size * 0.013);
}

export function barn() {
  const root = new T.Group();
  root.name = 'Timber granary';
  footing(root);
  box(root, plaster, 0, (sillHeight + eaves) / 2, 0, wallWidth, eaves - sillHeight, halfDepth * 2);
  const front = endWall(root, 1);
  const back = endWall(root, -1);
  sideWall(root, -1);
  sideWall(root, 1);
  gables(root, front, back);
  granaryMark(front);
  roof(root);
  entry(root);
  sack(root, -1.35, 1.69, 0.8, 0.35, 0xbc976c);
  sack(root, -1.62, 1.92, 0.57, 1.12, 0xa47a54);
  sack(root, 1.32, 1.7, 0.72, -0.55, 0xc3a276);
  return root;
}
