import * as T from 'three';
import { BOTTOM_CAP, box, mesh, omitGroups, rod, TOP_CAP } from './geo.js';

// The palm closes on the handle here. Godot uses the same pivot for the wrist.
const grip = [.186, .340, .003];
const wood = 0xa56e43;
const leather = 0x624032;
const iron = 0x687981;
const steel = 0xc4d2d3;

function point(x, y, z) {
  return [grip[0] + x, grip[1] + y, grip[2] + z];
}

function handle(tool, length, rise) {
  // The head socket encloses the upper end of each shaft.
  omitGroups(rod(tool, wood, point(0, 0, -.122), point(0, rise, length), .019, .014, 5), TOP_CAP);
  rod(tool, leather, point(0, 0, -.084), point(0, 0, .072), .022, .021, 4);
}

export function addHoe(tool) {
  handle(tool, .526, .009);
  rod(tool, iron, point(0, .008, .472), point(0, .009, .534), .026, .023, 6);
  box(tool, iron, ...point(0, -.029, .526), .226, .074, .026).rotation.x = -.23;
  box(tool, steel, ...point(0, -.071, .535), .248, .023, .023).rotation.x = -.23;
}

export function addAxe(tool) {
  handle(tool, .444, .022);
  rod(tool, iron, point(0, .019, .399), point(0, .024, .461), .028, .027, 6);
  // The cheek flares to a broad cutting edge. A bevel tapers both sides to the bit.
  const profile = new T.Shape();
  profile.moveTo(.398, .052);
  profile.lineTo(.465, .073);
  profile.quadraticCurveTo(.477, -.033, .533, -.138);
  profile.quadraticCurveTo(.465, -.173, .386, -.150);
  profile.quadraticCurveTo(.421, -.049, .398, .052);
  const cheek = new T.ExtrudeGeometry(profile, {
    depth: .022, bevelEnabled: true, bevelThickness: .009,
    bevelSize: .009, bevelSegments: 1, curveSegments: 2,
  });
  const position = cheek.getAttribute('position');
  const colors = [];
  const metal = new T.Color();
  for (let i = 0; i < position.count; i++) {
    const edge = position.getY(i) < -.112;
    metal.setHex(edge ? steel : iron);
    colors.push(metal.r, metal.g, metal.b);
  }
  cheek.setAttribute('color', new T.Float32BufferAttribute(colors, 3));
  cheek.translate(0, 0, -.011);
  cheek.rotateY(-Math.PI / 2);
  mesh(tool, cheek, 0xffffff, ...grip);
}

export function addChoppingLog(tool) {
  const stump = new T.CylinderGeometry(.104, .120, .118, 7);
  const { position, normal } = stump.attributes;
  const colors = [];
  const wood = new T.Color();
  for (let i = 0; i < position.count; i++) {
    const rim = Math.hypot(position.getX(i), position.getZ(i)) > .01;
    if (normal.getY(i) > .95) {
      wood.setHex(rim ? 0xc68a4f : 0xe4b87a);
    } else {
      wood.setHex(position.getX(i) * position.getZ(i) > 0 ? 0x61422d : 0x8b5835);
    }
    colors.push(wood.r, wood.g, wood.b);
  }
  stump.setAttribute('color', new T.Float32BufferAttribute(colors, 3));
  omitGroups(mesh(tool, stump, 0xffffff, grip[0], .059, .575), BOTTOM_CAP);
}
