import * as T from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { bake, ball, BOTTOM_CAP, box, cyl, group, mesh, omitGroups, rod, TOP_CAP } from './geo.js';
import { addAxe, addChoppingLog, addHoe } from './work-tools.js';

const ico = new T.IcosahedronGeometry(1);
const face = new T.SphereGeometry(1, 10, 7);
const scalp = new T.SphereGeometry(1, 10, 4, 0, 2 * Math.PI, 0, .64 * Math.PI);

export function gaitModel(name) {
  const root = group();
  root.name = name;
  const pieces = [];
  // UV.x selects the moving part and UV.y masks the dye in Godot.
  function part(motion = 0, dyed = 0) {
    const model = group();
    pieces.push({ model, motion, dyed });
    return model;
  }

  function finish() {
    const geometry = mergeGeometries(pieces.map(({ model, motion, dyed }) => {
      const surface = bake(model).children[0].geometry;
      const uv = new Float32Array(surface.getAttribute('position').count * 2);
      for (let i = 0; i < uv.length; i += 2) {
        uv[i] = motion;
        uv[i + 1] = dyed;
      }
      surface.setAttribute('uv', new T.BufferAttribute(uv, 2));
      return surface;
    }));
    mesh(root, geometry, new T.MeshStandardMaterial({ vertexColors: true, roughness: .92 })).name = 'SettlerMesh';
    return root;
  }

  return { part, finish };
}

export function addBootedLeg(leg, side, trousers, leather, sole, omitTrouserCaps = false) {
  const x = side * .072;
  const pantLeg = cyl(leg, trousers, x, .193, 0, .052, .039, .170, 7);
  // The settler's trouser ends stay inside the tunic and boots through the gait.
  if (omitTrouserCaps) omitGroups(pantLeg, TOP_CAP, BOTTOM_CAP);
  cyl(leg, leather, x, .083, 0, .046, .044, .101, 7);
  box(leg, sole, x, .010, .022, .096, .020, .159);
  ball(leg, leather, x, .044, .031, .047, .044, .080, ico);
}

export function createSettler() {
  const { part, finish } = gaitModel('Settler');
  const cloth = part(0, 1);
  const body = part();
  const skin = 0xe6a976, hair = 0x483124, linen = 0xe8d5a4;
  const leather = 0x644330, sole = 0x372b23;

  cyl(cloth, 0xffffff, 0, .431, 0, .127, .143, .223, 10).scale.z *= .70;
  // Keep the visible lower hem and belt rims. The skirt's upper cap is inside the belt.
  omitGroups(cyl(cloth, 0xddd8d2, 0, .286, 0, .133, .165, .107, 10), TOP_CAP).scale.z *= .70;
  cyl(body, leather, 0, .338, 0, .146, .151, .036, 10).scale.z *= .73;
  box(body, 0xc99d58, 0, .338, .106, .054, .038, .015);
  omitGroups(box(body, sole, 0, .338, .115, .031, .020, .006), 5);  // The rear face is inside the buckle.
  const pouch = ball(body, 0x936747, .119, .291, -.047, .056, .063, .046, ico);
  pouch.rotation.z = .22;
  box(body, leather, .120, .333, -.048, .059, .025, .067).rotation.z = .22;

  // The head and torso cover the neck ends; the exposed upper scarf rim remains.
  omitGroups(cyl(body, skin, 0, .546, 0, .056, .065, .083), TOP_CAP, BOTTOM_CAP);
  omitGroups(cyl(body, linen, 0, .535, 0, .071, .101, .049), BOTTOM_CAP).scale.z *= .87;
  ball(body, linen, .035, .506, .076, .023, .057, .020, ico).rotation.z = .40;
  ball(body, 0xf5dfb0, .019, .523, .083, .028, .024, .024, ico);

  ball(body, skin, 0, .661, .007, .119, .119, .112, face);
  ball(body, hair, 0, .682, -.018, .128, .119, .114, scalp);
  ball(body, hair, -.028, .746, .050, .090, .038, .069, ico).rotation.z = -.29;
  ball(body, 0x5f402a, .036, .754, .026, .083, .038, .077, ico).rotation.z = .32;
  ball(body, 0xeeaf7f, 0, .649, .115, .022, .028, .023, ico);
  box(body, 0xa06449, 0, .614, .109, .035, .008, .010);

  for (const [side, legMotion, armMotion] of [[-1, .25, .75], [1, .50, 1]]) {
    ball(body, skin, side * .112, .646, .009, .025, .034, .021, ico);
    ball(body, 0x332521, side * .044, .674, .109, .012, .014, .010, ico);
    box(body, hair, side * .044, .696, .104, .031, .010, .009).rotation.z = -side * .16;

    const arm = part(armMotion);
    const sleeve = part(armMotion, 1);
    rod(sleeve, 0xeae5de, [side * .130, .502, 0], [side * .174, .389, 0], .058, .041, 7);
    rod(arm, linen, [side * .174, .389, 0], [side * .182, .363, 0], .043, .037, 7);
    ball(arm, skin, side * .186, .340, .003, .035, .042, .033, ico);

    addBootedLeg(part(legMotion), side, 0x565147, leather, sole, true);
  }

  addHoe(part(1.25));
  addAxe(part(1.50));
  addChoppingLog(part(1.75));
  return finish();
}
