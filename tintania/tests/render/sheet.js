// A sheet of models, each in its own cell: { size, columns, cell: [w, h], file, pick: [...] }
// file: { cells: [{ name, box: [lo, hi], parts, yaw, pitch }] }
import * as THREE from 'three';
import { addParts, color, light, renderer } from '/paper.js';
const q = JSON.parse(decodeURIComponent(location.hash.slice(1)));
const data = await (await fetch('/file/' + encodeURIComponent(q.file))).json();
const r = renderer(...q.size); r.autoClear = false; r.setScissorTest(true);
document.body.style.cssText = 'margin:0;position:relative;font:13px system-ui;color:#333';
const [cw, ch] = q.cell;
const cells = data.cells;
for (const [i, cell] of cells.entries()) {
  const x = (i % q.columns) * cw, y = Math.floor(i / q.columns) * ch;
  const scene = new THREE.Scene(); scene.background = color(cell.back || [.80, .88, .95]);
  addParts(scene, cell.parts);
  const lo = new THREE.Vector3(...cell.box[0]), hi = new THREE.Vector3(...cell.box[1]);
  const size = hi.clone().sub(lo), middle = lo.clone().add(hi).multiplyScalar(.5);
  const floor = new THREE.Mesh(new THREE.PlaneGeometry(400, 400).rotateX(-Math.PI / 2), new THREE.MeshStandardMaterial({ color: color([.9, .9, .88]), roughness: 1 }));
  floor.receiveShadow = true; if (cell.floor !== false) scene.add(floor);
  light(scene, middle, Math.max(size.x, size.y, size.z) * 1.1 + 4, { direction: [-.5, 1, -.62] });
  // A figure as tall as a player, for scale
  if (cell.figure !== false) {
    const skin = new THREE.MeshStandardMaterial({ color: color([.35, .36, .42]), roughness: 1 });
    const box = (px, py, sx, sy, sz) => { const m = new THREE.Mesh(new THREE.BoxGeometry(sx, sy, sz), skin); m.position.set(hi.x + 2 + px, py, middle.z); m.castShadow = true; scene.add(m); };
    box(0, 4.7, 1.1, 1.1, 1.1); box(0, 3.1, 1.8, 2, .9); box(-.45, 1.05, .8, 2.1, .8); box(.45, 1.05, .8, 2.1, .8);
  }
  const yaw = THREE.MathUtils.degToRad(cell.yaw ?? 28), pitch = THREE.MathUtils.degToRad(cell.pitch ?? 14);
  const look = new THREE.Vector3(Math.sin(yaw) * Math.cos(pitch), Math.sin(pitch), -Math.cos(yaw) * Math.cos(pitch));
  const fov = 28, aspect = cw / ch, camera = new THREE.PerspectiveCamera(fov, aspect, .5, 4000);
  const corners = []; for (const a of [lo.x, hi.x + (cell.figure !== false ? 3 : 0)]) for (const b of [Math.max(lo.y, -2), hi.y]) for (const c of [lo.z, hi.z]) corners.push(new THREE.Vector3(a, b, c));
  camera.position.copy(middle).add(look); camera.lookAt(middle); camera.updateMatrixWorld();
  const inv = camera.quaternion.clone().invert(); let distance = 0;
  const tan = Math.tan(THREE.MathUtils.degToRad(fov / 2)) * .9;
  for (const c of corners) { const p = c.clone().sub(middle).applyQuaternion(inv); distance = Math.max(distance, Math.abs(p.y) / tan + p.z, Math.abs(p.x) / (tan * aspect) + p.z); }
  camera.position.copy(middle).addScaledVector(look, distance); camera.updateMatrixWorld();
  r.setViewport(x, q.size[1] - y - ch, cw, ch); r.setScissor(x, q.size[1] - y - ch, cw - 2, ch - 2); r.clear(); r.render(scene, camera);
  const label = document.createElement('div'); label.textContent = `${cell.name}  ${cell.parts.length}`; label.style.cssText = `position:absolute;left:${x + 8}px;top:${y + 6}px`;
  document.body.appendChild(label);
}
document.title = 'done';
