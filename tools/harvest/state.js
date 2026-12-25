import { CatmullRomCurve3, MathUtils, Vector3 } from 'three';

export const farm = { x: -3.29, z: -.50 };
export const granary = { x: 3.37, z: -1.31, angle: -.42 };
const drop = new Vector3(
  granary.x + 2.69*Math.sin(granary.angle), 0,
  granary.z + 2.69*Math.cos(granary.angle)
);

export const path = new CatmullRomCurve3([
  new Vector3(-3.32,0,2.05), new Vector3(-2.08,0,2.31),
  new Vector3(-.68,0,2.52), new Vector3(.66,0,2.39),
  new Vector3(1.72,0,1.94), drop,
]);
const length = path.getLength();
const ramp = .39;
const outward = length/.77 + ramp;
const homeward = length/1.1 + ramp;
const rest = 2.45;
export const duration = outward + homeward + 2*rest;
export const start = outward * .545;
export const state = {
  time: start, running: true, rate: 1, camera: 'all',
  actor: new Vector3(), yaw: 0, load: 1, distance: 0, walking: 1,
  bend: 0,
};

function walk(t, period) {
  // Integrate trapezoidal velocity rather than moving the feet on a clock.
  const edge = Math.min(t,period-t);
  const speed = MathUtils.clamp(edge/ramp,0,1);
  let travel = edge < ramp ? edge*edge/(2*ramp) : edge-ramp*.5;
  if (t > period/2) travel = period-ramp-travel;
  return [travel/(period-ramp),speed];
}

export function sample(s) {
  const t = s.time % duration;
  const outbound = t < outward + rest;
  const period = outbound ? outward : homeward;
  const local = outbound ? t : t-outward-rest;
  const idle = Math.max(local-period,0);
  const [progress, speed] = walk(Math.min(local,period),period);
  const f = outbound ? progress : 1-progress;
  const turn = MathUtils.smootherstep(idle,1.04,rest-.12);
  const transfer = MathUtils.smoothstep(idle,.29,.9);
  s.bend = Math.sin(Math.PI*MathUtils.smoothstep(idle,0,1.1));
  s.load = outbound ? 1-transfer : transfer;
  s.walking = speed;
  s.distance = length*(progress+(outbound?0:1));
  path.getPointAt(f,s.actor);
  const tangent = path.getTangentAt(f);
  s.yaw = Math.atan2(tangent.x,tangent.z) + Math.PI*(outbound ? turn : 1-turn);
  return s;
}

export function tick(dt) {
  if (state.running) state.time += dt*state.rate;
  return sample(state);
}
