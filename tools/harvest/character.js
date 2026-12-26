import * as T from 'three';
import {group, box, ball, rod, cyl} from './geo.js';

export const STRIDE = 0.96;

const TAU = Math.PI * 2;
const UP = new T.Vector3(0, 1, 0);
const DOWN = new T.Vector3(0, -1, 0);
const cloth = 0x17786f;
const clothShade = 0x0e554e;
const clothLight = 0x31a293;
const ochre = 0xe5ac52;
const straw = 0xdfac5d;
const strawLight = 0xf4c975;
const strawShade = 0xa76d3b;
const scarlet = 0xb53e35;
const scarletLight = 0xd85743;
const linen = 0xf0d4a2;
const linenShade = 0xc6a16f;
const skin = 0xde9a6e;
const skinLight = 0xf2b582;
const skinShade = 0xb97252;
const hair = 0x64382b;
const hairLight = 0x86503a;
const leather = 0x6e422d;
const leatherLight = 0xa7653c;
const leatherDark = 0x482d26;
const pants = 0x7c533b;
const metals = 0xf4c36a;

const materials = new Map();
function material(color) {
  if (!materials.has(color)) {
    materials.set(color, new T.MeshStandardMaterial({
      color,
      roughness: 0.92,
      flatShading: true,
    }));
  }
  return materials.get(color);
}

function mesh(parent, geometry, color) {
  const object = new T.Mesh(geometry, material(color));
  object.castShadow = true;
  object.receiveShadow = true;
  parent.add(object);
  return object;
}

function namedGroup(parent, name, x = 0, y = 0, z = 0) {
  const object = group(parent, x, y, z);
  object.name = name;
  return object;
}

function profile(parent, color, sides, sections, sample) {
  const vertices = [];
  const triangles = [];
  for (const section of sections) {
    for (let side = 0; side < sides; side++) {
      const angle = side * TAU / sides;
      const [y, xRadius, zRadius, z = 0] = section;
      vertices.push(...(sample ? sample(angle, section) : [
        Math.sin(angle) * xRadius, y, z + Math.cos(angle) * zRadius,
      ]));
    }
  }
  for (let row = 0; row < sections.length - 1; row++) {
    for (let side = 0; side < sides; side++) {
      const next = (side + 1) % sides;
      const lower = row * sides;
      const upper = lower + sides;
      // A zero-radius ring is one point, so only emit the triangle with an edge.
      if (sections[row][1] > 0) triangles.push(lower + side, lower + next, upper + side);
      if (sections[row + 1][1] > 0) triangles.push(lower + next, upper + next, upper + side);
    }
  }
  const geometry = new T.BufferGeometry();
  geometry.setAttribute('position', new T.Float32BufferAttribute(vertices, 3));
  geometry.setIndex(triangles);
  const facets = geometry.toNonIndexed();
  geometry.dispose();
  facets.computeVertexNormals();
  return mesh(parent, facets, color);
}

function stitch(parent, color, radius, points) {
  for (let index = 1; index < points.length; index++) {
    rod(parent, color, points[index - 1], points[index], radius);
  }
}

function curveTube(parent, color, points, radius, closed = false) {
  const curve = new T.CatmullRomCurve3(
    points.map(point => new T.Vector3(...point)),
    closed,
  );
  return mesh(parent, new T.TubeGeometry(curve, points.length, radius, 4, closed), color);
}

function strap(parent, points) {
  const vertices = [];
  const triangles = [];
  const edges = [[], []];
  for (let index = 0; index < points.length; index++) {
    const [x, y, z] = points[index];
    const before = points[Math.max(0, index - 1)];
    const after = points[Math.min(points.length - 1, index + 1)];
    const dy = after[1] - before[1];
    const dz = after[2] - before[2];
    const length = Math.hypot(dy, dz);
    const ny = -dz / length;
    const nz = dy / length;
    for (const face of [0.004, -0.004]) {
      vertices.push(x - 0.026, y + ny * face, z + nz * face,
        x + 0.026, y + ny * face, z + nz * face);
    }
    edges[0].push([x - 0.023, y + ny * 0.006, z + nz * 0.006]);
    edges[1].push([x + 0.023, y + ny * 0.006, z + nz * 0.006]);

    if (index === 0) continue;
    const a = (index - 1) * 4;
    const b = index * 4;
    triangles.push(a, a + 1, b, a + 1, b + 1, b,
      a + 3, a + 2, b + 2, a + 3, b + 2, b + 3,
      a + 2, a, b, a + 2, b, b + 2,
      a + 1, a + 3, b + 3, a + 1, b + 3, b + 1);
  }
  const geometry = new T.BufferGeometry();
  geometry.setAttribute('position', new T.Float32BufferAttribute(vertices, 3));
  geometry.setIndex(triangles);
  const facets = geometry.toNonIndexed();
  geometry.dispose();
  facets.computeVertexNormals();
  mesh(parent, facets, leather);
  for (const edge of edges) stitch(parent, leatherLight, 0.0037, edge);
}

function createHat(parent) {
  const hat = group(parent, 0, 0.132, 0.012);
  hat.rotation.set(0.035, -0.07, -0.11);
  const brimPoint = (angle, section) => {
    const [y, xRadius, zRadius, z = 0] = section;
    const rear = Math.cos(angle) < 0 ? 0.67 : 1;
    const ripple = 0.009 * Math.cos(3 * angle) + 0.004 * Math.sin(7 * angle);
    return [xRadius * Math.sin(angle), y + ripple, z + zRadius * Math.cos(angle) * rear];
  };
  profile(hat, straw, 32, [
    [0.005, 0.175, 0.165], [-0.020, 0.279, 0.273], [-0.012, 0.304, 0.294],
    [0.012, 0.303, 0.292], [0.017, 0.233, 0.232], [0.031, 0.156, 0.156],
  ], brimPoint);
  curveTube(hat, strawShade, Array.from({length: 40}, (_, index) =>
    brimPoint(index * TAU / 40, [-0.002, 0.304, 0.294])), 0.008, true);
  for (let index = 0; index < 36; index++) {
    const angle = index * TAU / 36;
    rod(hat, index % 3 === 0 ? strawShade : strawLight,
      brimPoint(angle, [0.021, 0.245, 0.239]),
      brimPoint(angle + 0.024, [0.018, 0.291, 0.280]), 0.0028);
  }
  profile(hat, strawLight, 18, [
    [0.008, 0.171, 0.173], [0.089, 0.160, 0.155, 0.005],
    [0.171, 0.140, 0.139, 0.002], [0.206, 0.117, 0.124, -0.008],
    [0.224, 0, 0, -0.011],
  ]);
  profile(hat, scarlet, 24, [[0.026, 0.173, 0.174], [0.076, 0.165, 0.160, 0.004]]);
  profile(hat, clothShade, 24, [[0.037, 0.1735, 0.173], [0.048, 0.170, 0.169, 0.002]]);
  for (const height of [0.087, 0.106, 0.125, 0.144, 0.163, 0.181]) {
    const radius = 0.168 - 0.242 * (height - 0.063);
    curveTube(hat, straw, Array.from({length: 24}, (_, index) => {
      const angle = index * TAU / 24;
      return [Math.sin(angle) * radius, height + 0.0015 * Math.sin(angle * 4),
        0.002 + Math.cos(angle) * (radius - 0.006)];
    }), 0.0024, true);
  }
  ball(hat, metals, 0.128, 0.055, 0.115, 0.015, 0.017, 0.009);
}

function createFace(head) {
  profile(head, skinLight, 14, [
    [-0.183, 0, 0, 0.034], [-0.166, 0.087, 0.092, 0.036], [-0.126, 0.130, 0.122, 0.034],
    [-0.051, 0.154, 0.141, 0.022], [0.044, 0.150, 0.144, 0.009],
    [0.111, 0.123, 0.112, -0.002], [0.141, 0, 0, -0.016],
  ]);
  ball(head, hair, 0, 0.041, -0.059, 0.153, 0.117, 0.116);
  const eyes = [];
  for (const [side, suffix] of [[-1, 'left'], [1, 'right']]) {
    ball(head, skin, side * 0.15, -0.049, 0.026, 0.041, 0.061, 0.032);
    ball(head, skinShade, side * 0.172, -0.050, 0.047, 0.011, 0.027, 0.011);
    ball(head, metals, side * 0.171, -0.091, 0.044, 0.012, 0.013, 0.010);
    const sideburn = ball(head, hair, side * 0.127, -0.010, -0.032, 0.042, 0.095, 0.057);
    sideburn.rotation.x = -0.29;
    ball(head, hairLight, side * 0.139, 0.055, 0.022, 0.033, 0.069, 0.063);

    const cheek = ball(head, 0xdb8469, side * 0.101, -0.079, 0.132, 0.027, 0.021, 0.009);
    cheek.rotation.y = side * 0.61;
    const eye = namedGroup(head, 'carrier_eye_' + suffix, side * 0.063, -0.018, 0.144);
    eye.rotation.y = side * 0.36;
    ball(eye, skinShade, 0, 0, 0.002, 0.0325, 0.027, 0.017);
    ball(eye, 0xffe8bd, 0, -0.002, 0.008, 0.027, 0.020, 0.014);
    ball(eye, 0x472e25, -side * 0.003, -0.001, 0.019, 0.0125, 0.016, 0.005);
    ball(eye, 0xfff0d3, -0.005 - side * 0.003, 0.005, 0.023, 0.0047, 0.0045, 0.0025);
    eyes.push(eye);

    stitch(head, hair, 0.0085, [
      [side * 0.032, 0.018, 0.154], [side * 0.059, 0.027 + side * 0.005, 0.152],
      [side * 0.087, 0.023 + side * 0.003, 0.144],
    ]);
    for (const [x, y, z] of [[0.077, -0.066, 0.152], [0.093, -0.061, 0.145],
      [0.107, -0.066, 0.136], [0.089, -0.076, 0.147]]) {
      ball(head, 0xa5674e, side * x, y, z, 0.0034, 0.0032, 0.0026);
    }
  }
  for (const [x, y, z, tilt] of [[-0.10, 0.078, 0.090, -0.42], [-0.054, 0.094, 0.108, -0.48],
    [0.004, 0.100, 0.115, -0.56], [0.066, 0.092, 0.102, -0.66],
    [0.111, 0.073, 0.078, -0.76]]) {
    const lock = ball(head, x < 0 ? hair : hairLight, x, y, z, 0.042, 0.063, 0.044);
    lock.rotation.z = tilt;
  }
  ball(head, skin, 0, -0.046, 0.155, 0.027, 0.041, 0.028);
  ball(head, skinLight, 0, -0.060, 0.180, 0.028, 0.020, 0.024);
  stitch(head, 0x8c4a39, 0.0062, [
    [-0.034, -0.106, 0.155], [-0.018, -0.119, 0.159], [0.004, -0.122, 0.160],
    [0.023, -0.117, 0.159], [0.039, -0.104, 0.153],
  ]);
  rod(head, 0xf6c39a, [-0.013, -0.131, 0.157], [0.014, -0.131, 0.157], 0.0039);
  createHat(head);
  return eyes;
}

function createBasket(spine, compact) {
  const basket = namedGroup(spine, 'carrier_basket', 0, 0.106, -0.331);
  basket.rotation.x = -0.10;
  const sides = compact ? 12 : 24;
  const height = 0.444;
  const radii = y => [0.191 + 0.080 * y / height, 0.142 + 0.060 * y / height];
  const basketPoint = (angle, y, ripple = 0) => {
    const [x, z] = radii(y);
    return [Math.sin(angle) * (x + ripple), y, Math.cos(angle) * (z + ripple)];
  };
  const shell = [[0, 0, 0], [0, 0.181, 0.132]];
  shell.push([height, 0.260, 0.191], [height, 0.238, 0.169],
    [0.044, 0.158, 0.108], [0.044, 0, 0]);
  profile(basket, 0xa26635, sides, shell);
  const weave = [0xb1743c, 0xc28544, 0xd29a51, 0xb87b41, 0xd8a45a];
  for (let row = 0; row < 14; row += compact ? 3 : 1) {
    const y = 0.018 + row * 0.0315;
    const points = Array.from({length: sides * 2}, (_, index) => {
      const angle = index * TAU / (sides * 2);
      const wave = Math.cos(angle * sides / 2 + row * Math.PI) * 0.009;
      return basketPoint(angle, y + 0.002 * Math.sin(angle * 5 + row), wave);
    });
    curveTube(basket, weave[row % weave.length], points, 0.0115, true);
  }
  for (let side = 0; !compact && side < sides; side++) {
    const angle = side * TAU / sides;
    const points = Array.from({length: 15}, (_, row) =>
      basketPoint(angle + 0.009 * Math.sin(row * Math.PI / 3 + side),
        row * height / 14, 0.0005 + 0.005 * Math.cos(row * Math.PI + Math.PI * side)));
    curveTube(basket, side % 3 === 0 ? 0xdeae63 : 0xb17a43, points, 0.008);
  }
  for (const [y, color, radius] of [[0.012, 0x8b542e, 0.020], [height - 0.015, 0x8f5d36, 0.021],
    [height, 0xe5b66d, 0.024], [height + 0.013, 0xb97d41, 0.010]]) {
    const points = Array.from({length: sides * 2}, (_, index) =>
      basketPoint(index * TAU / (sides * 2), y, 0.001));
    curveTube(basket, color, points, radius, true);
  }
  for (let side = 0; side < sides; side++) {
    const angle = side * TAU / sides;
    rod(basket, 0xf0c47d, basketPoint(angle - 0.028, height - 0.016, 0.020),
      basketPoint(angle + 0.030, height + 0.018, 0.020), 0.0068);
  }

  const stalks = namedGroup(basket, 'carrier_rice', 0, height - 0.19, -0.015);
  const grainColors = [0xffcb31, 0xffae12, 0xffe57b, 0xffbf23, 0xe69019];
  // Fill the mouth of the basket with several dense tied bundles.
  for (const [cx,cz,tilt] of [[-.113,.003,.29],[.11,-.003,-.24],[0,-.057,.026]]) {
    const bundle=group(stalks,cx,.086,cz);
    bundle.rotation.set(-.26,0,tilt);
    for(let k=0;k<(compact?8:17);k++){
      const a=k*2.4, r=.04+.036*(k%4)/3;
      const x=r*Math.sin(a), z=r*Math.cos(a);
      const y=.39+.113*(.5+.5*Math.sin(k*4));
      const color=grainColors[k%5];
      rod(bundle,color,[x,.01,z],[x*.8,.258,z*.8],.021,.014,5);
      rod(bundle,color,[x*.8,.258,z*.8],[x*1.8,y,z*1.8-.048],.014,.021,5);
      const tip=cyl(bundle,color,x*1.8,y+.031,z*1.8-.061,.008,.026,.105,6);
      tip.rotation.x=-.33;
    }
    for(let i=0;i<2;i++) cyl(bundle,i?0x8a471c:0xc37a31,0,.257+.018*i,0,.081,.081,.019,9);
  }
  // The tied bundles read clearly at village scale without individual grains.
  if (compact) return stalks;
  for (let index = 0; index < 19; index++) {
    const angle = index * 2.39996323;
    const span = 0.29 + 0.71 * Math.sqrt(index / 18);
    const stalkHeight = 0.72 + 0.26 * (0.5 + 0.5 * Math.sin(index * 3.37));
    const fanX = Math.sin(angle) * 0.43 * span;
    const fanZ = Math.cos(angle) * 0.19 * span - 0.26;
    const stemPoint = t => [
      Math.sin(angle) * (0.09 * span + 0.08 * t) + fanX * (t * t),
      stalkHeight * (t - 0.22 * t * t * t * t),
      -0.025 + Math.cos(angle) * 0.080 * span + fanZ * (t * t),
    ];
    curveTube(stalks, index % 4 === 0 ? 0xbe8a49 : 0xd9a753,
      Array.from({length: 12}, (_, node) => stemPoint(node / 11)), 0.008);
    for (let grainIndex = 0; grainIndex < 9; grainIndex++) {
      const t = 0.63 + 0.039 * grainIndex;
      const base = stemPoint(t);
      const yaw = angle + 1.25 + Math.PI * grainIndex;
      const branch = (0.048 + 0.028 * Math.sin(Math.PI * (grainIndex + 1) / 10)) * (1 - (t - 0.58));
      const end = [base[0] + Math.sin(yaw) * branch, base[1] - 0.052 + 0.021 * t,
        base[2] + Math.cos(yaw) * branch];
      rod(stalks, 0xd5a04a, base, end, 0.0024);
      const direction = new T.Vector3(...end).sub(new T.Vector3(...base)).normalize();
      const grain = ball(stalks, grainColors[(index * 3 + grainIndex) % grainColors.length],
        end[0], end[1], end[2], 0.0174, 0.032, 0.014);
      grain.quaternion.setFromUnitVectors(UP, direction);
    }
  }
  return stalks;
}

const THIGH = 0.373;
const SHIN = 0.350;
const ARM = 0.235;
const FOREARM = 0.230;
const STANCE = 0.60;

function createLeg(rig, side, suffix) {
  const thigh = namedGroup(rig, 'carrier_thigh_' + suffix, side * 0.121, 0, 0);
  ball(thigh, pants, 0, -0.117, 0.006, 0.098, 0.195, 0.101);
  cyl(thigh, pants, 0, -0.256, 0.010, 0.087, 0.071, 0.159, 9);
  const shin = namedGroup(thigh, 'carrier_shin_' + suffix, 0, -THIGH, 0);
  ball(shin, 0x84583d, 0, -0.031, 0.013, 0.072, 0.101, 0.079);
  cyl(shin, leather, 0, -0.223, 0.001, 0.073, 0.059, 0.285, 9);
  ball(shin, leather, 0, -SHIN, .001, .062, .063, .069);
  cyl(shin, leatherDark, 0, -0.104, 0.002, 0.077, 0.075, 0.035, 9);
  for (const y of [-0.153, -0.190, -0.227]) {
    rod(shin, leatherLight, [-0.031, y + 0.011, 0.066], [0.027, y - 0.003, 0.067], 0.0045);
  }
  const foot = namedGroup(shin, 'carrier_foot_' + suffix, 0, -SHIN, 0);
  const sole = cyl(foot, leatherDark, 0, -0.079, 0.053, 1, 1, .035, 12);
  sole.scale.set(.088,.035,.142);
  ball(foot, leather, 0, -0.034, 0.048, 0.081, 0.060, 0.136);
  ball(foot, leatherLight, 0, -0.039, 0.126, 0.074, 0.044, 0.07);
  return {thigh, shin, foot};
}

function createArm(spine, side, suffix) {
  const shoulder = new T.Vector3(side * 0.204, 0.472, 0.004);
  const handTarget = new T.Vector3(side * 0.145, 0.318, 0.212);
  const upper = namedGroup(spine, 'carrier_arm_' + suffix, ...shoulder.toArray());
  ball(upper, linen, 0, -0.131, 0, 0.078, 0.089, 0.08);
  ball(upper, cloth, 0, -0.026, -0.003, 0.095, 0.093, 0.097);
  cyl(upper, clothLight, 0, -0.088, 0, 0.088, 0.086, 0.03, 10);
  cyl(upper, linenShade, 0, -0.168, 0.002, 0.065, 0.062, 0.111, 9);
  const fore = namedGroup(upper, 'carrier_forearm_' + suffix, 0, -ARM, 0);
  ball(fore, linen, 0, -0.040, 0, 0.060, 0.087, 0.061);
  cyl(fore, linen, 0, -0.113, 0, 0.053, 0.044, 0.138, 9);
  cyl(fore, clothShade, 0, -0.176, 0, 0.053, 0.053, 0.041, 9);
  cyl(fore, clothLight, 0, -0.189, 0, 0.055, 0.055, 0.012, 9);
  const hand = group(spine, ...handTarget.toArray());
  hand.rotation.z = side * -0.20;
  ball(hand, skin, side * 0.005, 0, -0.004, 0.049, 0.059, 0.033);
  for (let finger = 0; finger < 3; finger++) {
    const x = side * (0.030 - finger * 0.016);
    ball(hand, finger === 0 ? skin : skinLight, x, -0.012, 0.018, 0.015, 0.034, 0.016);
  }
  ball(hand, skinLight, -side * 0.029, 0.022, 0.010, 0.019, 0.029, 0.020);
  return {upper, fore, shoulder, handTarget, side};
}

function poseLeg(leg, phase, activity, pelvisHeight) {
  const swingProgress = Math.max(0, (phase - STANCE) / (1 - STANCE));
  const lift = Math.pow(Math.sin(Math.PI * swingProgress), 1.35);
  const recovery = swingProgress * swingProgress * (3 - 2 * swingProgress);
  const z = activity * (STRIDE * (STANCE / 2 - phase + recovery));
  const y = 0.097 + 0.162 * lift * activity - pelvisHeight;
  const reach = Math.min(Math.hypot(y, z), THIGH + SHIN - 0.001);
  const hip = Math.atan2(-z, -y) - Math.acos(
    (THIGH * THIGH + reach * reach - SHIN * SHIN) / (2 * THIGH * reach),
  );
  const knee = Math.acos((reach * reach - THIGH * THIGH - SHIN * SHIN) / (2 * THIGH * SHIN));
  const pitch = 0.24 * Math.sin(TAU * swingProgress) * lift * activity;
  leg.thigh.rotation.x = hip;
  leg.shin.rotation.x = knee;
  leg.foot.rotation.x = pitch - hip - knee;
}

function poseArm(arm, phase, activity) {
  const direction = arm.handTarget.clone().sub(arm.shoulder);
  const distance = direction.length();
  direction.divideScalar(distance);
  const pole = new T.Vector3(arm.side * 0.62, -1, -0.1 + arm.side * 0.21 * activity * Math.sin(phase));
  pole.addScaledVector(direction, -pole.dot(direction)).normalize();
  const along = (ARM * ARM + distance * distance - FOREARM * FOREARM) / (2 * distance);
  const elbow = arm.shoulder.clone().addScaledVector(direction, along)
    .addScaledVector(pole, Math.sqrt(ARM * ARM - along * along));
  arm.upper.quaternion.setFromUnitVectors(DOWN, elbow.clone().sub(arm.shoulder).normalize());
  const foreDirection = arm.handTarget.clone().sub(elbow).normalize();
  foreDirection.applyQuaternion(arm.upper.quaternion.clone().invert());
  arm.fore.quaternion.setFromUnitVectors(DOWN, foreDirection);
}

export function createCarrier(compact = false) {
  const root = namedGroup(null, 'carrier');
  const rig = namedGroup(root, 'carrier_pelvis');
  ball(rig, pants, 0, -0.007, 0.012, 0.198, 0.137, 0.133);
  const spine = namedGroup(rig, 'carrier_spine', 0, 0.03, 0);
  profile(spine, cloth, 12, [
    [-0.092, 0, 0, 0.016], [-0.083, 0.251, 0.201, 0.021], [0.105, 0.171, 0.133, 0.005],
    [0.284, 0.193, 0.149, 0.012], [0.455, 0.215, 0.133, 0.012],
    [0.513, 0.156, 0.107, 0.010], [0.543, 0, 0, 0.010],
  ]);
  profile(spine, clothShade, 12, [[-0.087, 0.254, 0.204, 0.021], [-0.051, 0.242, 0.194, 0.019]]);
  profile(spine, clothLight, 12, [[-0.065, 0.249, 0.201, 0.021], [-0.058, 0.247, 0.200, 0.020]]);
  profile(spine, leather, 14, [[0.090, 0.180, 0.139, 0.008], [0.144, 0.177, 0.135, 0.006]]);
  profile(spine, leatherLight, 14, [[0.134, 0.179, 0.138, 0.008], [0.140, 0.178, 0.138, 0.008]]);
  box(spine, metals, 0.019, 0.116, 0.156, 0.072, 0.053, 0.021);
  box(spine, leatherDark, 0.020, 0.116, 0.168, 0.043, 0.030, 0.013);
  rod(spine, metals, [-0.009, 0.117, 0.176], [0.023, 0.117, 0.176], 0.0038);
  for (const x of [-0.065, -0.10, -0.13]) {
    ball(spine, leatherDark, x, 0.116, 0.144 - 0.56 * Math.abs(x + 0.056), 0.004, 0.005, 0.004);
  }
  ball(spine, leatherDark, 0.164, 0.039, 0.060, 0.055, 0.108, 0.056);
  ball(spine, leatherLight, 0.172, 0.082, 0.095, 0.051, 0.045, 0.031);
  ball(spine, metals, 0.171, 0.071, 0.124, 0.009, 0.009, 0.004);
  rod(spine, clothShade, [0, 0.167, 0.153], [0, 0.440, 0.149], 0.008);
  for (const y of [0.197, 0.256, 0.315, 0.374]) {
    ball(spine, ochre, 0.010, y, 0.161, 0.012, 0.010, 0.007);
  }
  for (const side of [-1, 1]) {
    strap(spine, [
      [side * 0.158, 0.157, 0.117], [side * 0.144, 0.294, 0.167],
      [side * 0.145, 0.387, 0.167], [side * 0.146, 0.496, 0.124],
      [side * 0.150, 0.552, 0.030], [side * 0.153, 0.533, -0.080],
      [side * 0.163, 0.471, -0.194], [side * 0.174, 0.440, -0.246],
    ]);
    rod(spine, leather, [side * 0.158, 0.157, 0.117], [side * 0.224, 0.137, -0.085], 0.018);
    rod(spine, leatherDark, [side * 0.224, 0.137, -0.085], [side * 0.190, 0.167, -0.291], 0.018);
    box(spine, metals, side * 0.149, 0.242, 0.155, 0.047, 0.029, 0.014);
    box(spine, leatherDark, side * 0.149, 0.242, 0.163, 0.028, 0.016, 0.009);
  }
  cyl(spine, skin, 0, 0.543, 0.018, 0.071, 0.080, 0.150, 9);
  profile(spine, scarlet, 12, [
    [0.484, 0.120, 0.102, 0.020], [0.514, 0.111, 0.088, 0.025],
    [0.565, 0.089, 0.079, 0.019], [0.604, 0.071, 0.071, 0.023],
  ]);
  ball(spine, scarletLight, 0.086, 0.514, 0.105, 0.049, 0.036, 0.028);
  const scarf = namedGroup(spine, 'carrier_scarf', 0.087, 0.502, 0.122);
  const scarfLong = box(scarf, scarlet, 0.029, -0.075, 0.006, 0.055, 0.155, 0.020);
  scarfLong.rotation.set(0.13, -0.18, 0.34);
  const scarfShort = box(scarf, scarletLight, 0.052, -0.041, 0.000, 0.042, 0.106, 0.018);
  scarfShort.rotation.set(-0.09, -0.29, 0.68);

  const head = namedGroup(spine, 'carrier_head', 0, 0.717, 0.026);
  head.scale.setScalar(1.13);
  const eyes = createFace(head);
  const rice = createBasket(spine, compact);
  const [leftLeg, rightLeg] = [createLeg(rig, -1, 'left'), createLeg(rig, 1, 'right')];
  const arms = [createArm(spine, -1, 'left'), createArm(spine, 1, 'right')];

  function pose(distance, load, activity, time) {
    const step = ((distance / STRIDE) % 1 + 1) % 1;
    const phase = step * TAU;
    const idle = (1 - activity) * Math.sin(time * 2.4);
    const carry = T.MathUtils.clamp(load, 0, 1);
    rig.position.y = 0.744 + activity * (0.017 - 0.018 * Math.cos(phase * 2)) + 0.005 * idle;
    spine.rotation.x = 0.080 + carry * 0.072 + 0.025 * activity * Math.sin(phase * 2) + 0.007 * idle;
    spine.rotation.z = 0.027 * activity * Math.sin(phase) + 0.005 * idle;
    spine.rotation.y = 0.044 * activity * Math.sin(phase + 0.20);
    head.rotation.set(-spine.rotation.x * 0.70 + 0.009 * idle,
      -spine.rotation.y * 0.65 + 0.028 * idle, -spine.rotation.z * 0.70 - 0.020);
    const blink = Math.pow(Math.max(0, Math.cos((time - 1.5) * TAU / 4.6)), 280);
    for (const eye of eyes) eye.scale.y = 1 - 0.87 * (1 - activity) * blink;
    scarf.rotation.x = 0.10 + 0.11 * activity * Math.sin(phase * 2 + 0.6) + 0.02 * idle;
    scarf.rotation.z = 0.08 * activity * Math.sin(phase + 0.6);
    rice.rotation.x = -0.04 + 0.056 * activity * Math.sin(phase * 2 - 0.85);
    rice.rotation.z = 0.053 * activity * Math.sin(phase - 0.64);
    const amount = 0.0001 + 0.9999 * carry * carry * (3 - 2 * carry);
    rice.scale.setScalar(amount);

    poseLeg(leftLeg, step, activity, rig.position.y);
    poseLeg(rightLeg, (step + 0.5) % 1, activity, rig.position.y);
    for (const arm of arms) poseArm(arm, phase, activity);
  }

  pose(0, 1, 0, 0);
  return {root, pose};
}
