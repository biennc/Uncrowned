import * as T from 'three';
import { ball, box, cyl, group, mesh, rod } from './geo.js';
import { addBootedLeg, gaitModel } from './settler.js';

const ico = new T.IcosahedronGeometry(1);
const face = new T.SphereGeometry(1, 10, 7);
const crown = new T.SphereGeometry(1, 10, 5, 0, 2 * Math.PI, 0, .59 * Math.PI);
const gold = 0xe5ae54;
const gilt = 0xffd68a;
const violet = 0x734aa3;
const purple = 0x623786;
const lining = 0x4b2a68;

const candidates = {
  marta: { skin: 0xe8b68e, hair: 0x634039, tunic: 0x9e659e, boot: 0x593940, detail: coifAndLedger },
  tobin: { skin: 0xc88d62, hair: 0x50382d, tunic: 0x378782, boot: 0x614033, detail: hatAndSatchel },
  rurik: { skin: 0xd8a07d, hair: 0x624b43, tunic: 0x758895, boot: 0x493636, detail: helmetAndArmor },
};

function mantle(body) {
  // A folded half-cloak with separate weave and bound edge. The open front
  // leaves the arms free to swing about their shoulders in the game shader.
  const profiles = [
    { y: .551, x: .078, z: .076, drop: .016 },
    { y: .506, x: .166, z: .109, drop: .021 },
    { y: .360, x: .145, z: .124, drop: .098 },
    { y: .343, x: .142, z: .125, drop: .104 },
  ];
  const segments = 14;
  const rings = profiles.map(({ y, x, z, drop }) => Array.from({ length: segments + 1 }, (_, i) => {
    const t = i / segments;
    const angle = .65 + t * (2 * Math.PI - 1.30);
    const fall = Math.sin(Math.PI * t);
    const pleat = 1 + Math.cos(i * Math.PI) * .054 * fall;
    return [Math.sin(angle) * x * pleat, y - drop * fall, Math.cos(angle) * z * pleat - .010];
  }));
  for (let row = 0; row < rings.length - 1; row++) {
    for (let i = 0; i < segments; i++) {
      const [a, b, c, d] = [rings[row][i], rings[row + 1][i], rings[row + 1][i + 1], rings[row][i + 1]];
      const surface = new T.BufferGeometry();
      surface.setAttribute('position', new T.Float32BufferAttribute([...a, ...b, ...c, ...a, ...c, ...d], 3));
      surface.computeVertexNormals();
      mesh(body, surface, row === 2 ? gold : i % 2 === 0 ? violet : purple);
      const inside = surface.clone().scale(0.94, 1, 0.94);
      const points = inside.getAttribute('position');
      for (let vertex = 0; vertex < points.count; vertex += 3) {
        const x = points.getX(vertex), y = points.getY(vertex), z = points.getZ(vertex);
        points.setXYZ(vertex, points.getX(vertex + 1), points.getY(vertex + 1), points.getZ(vertex + 1));
        points.setXYZ(vertex + 1, x, y, z);
      }
      inside.computeVertexNormals();
      mesh(body, inside, lining);
    }
  }
  for (let row = 0; row < rings.length - 1; row++) {
    for (const i of [0, segments]) {
      rod(body, gilt, rings[row][i], rings[row + 1][i], .012, .011, 5);
    }
  }
}

function brooch(parent, y, z, radius) {
  const plate = cyl(parent, gold, 0, y, z, radius, radius * .92, .015, 8);
  plate.rotation.x = Math.PI / 2;
  box(parent, gilt, 0, y, z + Math.sign(z) * .011, radius, radius, .010).rotation.z = Math.PI / 4;
}

function coifAndLedger(body, arms) {
  const linen = 0xf9ebd1;
  ball(body, linen, 0, .689, -.026, .132, .131, .118, crown);
  ball(body, 0xe7d4bc, 0, .653, -.078, .113, .119, .068, ico);
  for (const side of [-1, 1]) {
    ball(body, linen, side * .105, .641, .004, .037, .102, .094, ico).rotation.z = -side * .18;
    rod(body, 0xfff1de, [side * .067, .747, .094], [side * .114, .647, .062], .015, .020, 6);
  }
  ball(body, 0xefe1c9, 0, .626, -.107, .062, .041, .052, ico);

  const ledger = group(arms[0], -.209, .379, .064);
  ledger.rotation.set(-.19, -.20, -.20);
  box(ledger, 0xfae5b6, 0, 0, 0, .047, .150, .106);
  box(ledger, 0x9b5040, -.030, 0, 0, .015, .166, .119);
  box(ledger, 0x904437, .030, 0, 0, .014, .166, .119);
  box(ledger, 0x583431, 0, 0, -.057, .072, .167, .013);
  box(ledger, gilt, -.040, .009, .031, .008, .024, .058);
  box(ledger, 0xac5468, .004, -.087, .031, .010, .033, .021);
}

function hatAndSatchel(body) {
  const hat = group(body, 0, .750, -.004);
  hat.rotation.set(-.10, 0, -.11);
  cyl(hat, 0xa86740, 0, 0, 0, .202, .198, .022, 12).scale.z *= .79;
  cyl(hat, 0x925232, 0, .048, 0, .094, .128, .084, 10).scale.z *= .84;
  cyl(hat, 0xe2ac60, 0, .021, 0, .125, .131, .020, 10).scale.z *= .84;
  box(hat, gilt, -.057, .022, .101, .035, .026, .014).rotation.z = .17;
  rod(hat, 0xf7cc82, [.101, .019, -.012], [.137, .145, -.041], .009, .003, 5);
  ball(hat, 0xeac28e, .135, .110, -.035, .024, .059, .010, ico).rotation.z = -.32;
  ball(body, 0x654231, -.024, .765, .054, .080, .027, .056, ico);
  ball(body, 0x513327, 0, .621, .112, .060, .012, .013, ico);

  const strap = box(body, 0x714530, 0, .425, .110, .037, .227, .020);
  strap.rotation.z = -.61;
  const satchel = group(body, .107, .312, .092);
  satchel.rotation.z = .15;
  ball(satchel, 0xb47643, 0, 0, 0, .085, .080, .052, face);
  box(satchel, 0xcb8a50, 0, .024, .048, .132, .071, .017);
  box(satchel, 0x73503b, 0, -.019, .052, .023, .067, .015);
  box(satchel, gilt, 0, -.012, .062, .031, .025, .010);
}

function helmetAndArmor(body, arms) {
  const steel = 0x607786;
  const edge = 0xb2c5cd;
  ball(body, steel, 0, .702, -.011, .137, .130, .125, crown);
  cyl(body, edge, 0, .679, -.010, .137, .135, .022, 10).scale.z *= .95;
  box(body, gold, 0, .672, .118, .029, .067, .017);
  ball(body, 0xbf7a4d, 0, .599, .085, .095, .072, .056, ico);
  ball(body, 0xe1a574, -.014, .576, .113, .058, .046, .034, ico);
  const crest = new T.Shape();
  crest.moveTo(-.099, .770);
  crest.lineTo(-.083, .876);
  crest.quadraticCurveTo(-.011, .924, .074, .840);
  crest.lineTo(.082, .779);
  crest.closePath();
  const ridge = new T.ExtrudeGeometry(crest, { depth: .043, bevelEnabled: false, curveSegments: 5 });
  ridge.rotateY(-Math.PI / 2).translate(.0215, 0, 0);
  mesh(body, ridge, 0x9f4754);
  for (const [i, side] of [-1, 1].entries()) {
    box(body, steel, side * .109, .650, .051, .048, .093, .044).rotation.z = -side * .14;
    ball(arms[i], steel, side * .148, .478, .012, .066, .035, .060, ico);
    ball(arms[i], edge, side * .148, .486, .014, .065, .020, .057, ico);
    rod(arms[i], steel, [side * .167, .423, .003], [side * .181, .366, .003], .043, .037, 7);
  }
}

export function createMayor(name) {
  const { part, finish } = gaitModel(name);
  const { skin, hair, tunic, boot, detail } = candidates[name];
  const body = part();
  cyl(body, tunic, 0, .428, 0, .133, .144, .228, 10).scale.z *= .73;
  cyl(body, tunic, 0, .287, 0, .134, .151, .103, 10).scale.z *= .71;
  cyl(body, 0x553945, 0, .332, 0, .144, .144, .035, 10).scale.z *= .75;
  box(body, gold, 0, .331, .111, .053, .034, .016);
  cyl(body, skin, 0, .548, 0, .064, .069, .076);
  cyl(body, 0xe8ceab, 0, .532, 0, .078, .088, .038).scale.z *= .85;
  ball(body, skin, 0, .657, .007, .116, .115, .109, face);
  ball(body, hair, 0, .684, -.034, .117, .109, .101, crown);
  ball(body, skin, 0, .649, .118, .024, .026, .024, ico);
  box(body, 0x854938, 0, .616, .108, .032, .009, .013);

  const arms = [];
  for (const [side, legMotion, armMotion] of [[-1, .25, .75], [1, .50, 1]]) {
    ball(body, skin, side * .111, .646, .004, .024, .031, .022, ico);
    ball(body, 0x30242a, side * .044, .673, .108, .012, .014, .010, ico);
    box(body, hair, side * .045, .695, .104, .033, .011, .012).rotation.z = -side * .13;
    const arm = part(armMotion);
    const x = side * .184;
    rod(arm, tunic, [side * .129, .502, 0], [side * .174, .389, 0], .058, .042, 8);
    rod(arm, gold, [side * .174, .392, 0], [x, .367, 0], .043, .038, 7);
    ball(arm, skin, x, .343, .005, .034, .039, .033, ico);
    arms.push(arm);
    const leg = part(legMotion);
    addBootedLeg(leg, side, 0x473649, boot, 0x342832);
    cyl(leg, 0x806057, side * .072, .127, 0, .047, .046, .021, 7);
  }
  detail(body, arms);
  mantle(body);
  brooch(body, .471, .120, .046);
  brooch(body, .377, -.144, .054);
  return finish();
}
