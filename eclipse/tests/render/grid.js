// Sheets of single models for reviews: every cell has its own camera, a player-sized figure
// and a floor with a line every stud (every ten studs under large objects).
//
// params: { size, columns, cell: [w, h], scenes: [catalogue files], items: [
//   { scene: 0, name, group, view: [yaw, pitch], label, frame: [{ scene, name, group }, ...] }
//   { image: "/path/picture.png", label }                    a reference picture
// ] }
// The camera is fitted to the model, or to all those named in `frame`: a model is then seen
// from exactly the same place before and after it was changed, and nothing is cut off.
import * as THREE from 'three';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { Pass } from 'three/addons/postprocessing/Pass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';
import { addParts, color, load, shapes } from '/materials.js';

const params = JSON.parse(decodeURIComponent(location.hash.slice(1)));
const [width, height] = params.size;
const [cw, ch] = params.cell;
const columns = params.columns;
const books = await Promise.all((params.scenes || []).map(file => load('/local/' + encodeURIComponent(file))));
const find = (book, item) => book.cells.find(c => c.name === item.name && (!item.group || c.group === item.group));

const renderer = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
renderer.setSize(width, height);
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = params.exposure ?? 1.35;
document.body.style.cssText = 'margin:0;position:relative;font:12px system-ui,sans-serif;color:#eee';
document.body.appendChild(renderer.domElement);

function figure(x, z) {
  const group = new THREE.Group(), skin = new THREE.MeshStandardMaterial({ color: color([.95, .55, .25]), roughness: .8 });
  const part = (shape, px, py, sx, sy, sz) => { const m = new THREE.Mesh(shapes[shape], skin); m.position.set(px, py, 0); m.scale.set(sx, sy, sz); m.castShadow = true; group.add(m); };
  part(3, 0, 4.65, 1.05, 1.15, 1.05); part(0, 0, 3.05, 1.7, 2, .95);
  for (const s of [-1, 1]) { part(0, s * .45, 1.02, .78, 2.05, .85); part(0, s * 1.16, 3.05, .6, 2, .8); }
  group.position.set(x, 0, z);
  return group;
}

function stage(item) {
  const cell = find(books[item.scene || 0], item);
  if (!cell) return null;
  const framed = [item.frame || []].flat().map(f => find(books[f.scene], f)).filter(Boolean);
  const boxes = (framed.length ? framed : [cell]).map(c => c.box);
  const scene = new THREE.Scene();
  scene.background = color(params.background || [.30, .31, .37]);
  addParts(scene, cell.parts, books[item.scene || 0].materials);
  const low = new THREE.Vector3(...[0, 1, 2].map(i => Math.min(...boxes.map(b => b[0][i]))));
  const high = new THREE.Vector3(...[0, 1, 2].map(i => Math.max(...boxes.map(b => b[1][i])))), size = high.clone().sub(low);
  const big = Math.max(size.x, size.y, size.z);
  const box = new THREE.Box3(low, high);
  const withFigure = item.figure !== false && big > 3;
  const yaw = THREE.MathUtils.degToRad(item.view?.[0] ?? cell.yaw ?? 32), pitch = THREE.MathUtils.degToRad(item.view?.[1] ?? 12);
  const look = new THREE.Vector3(Math.sin(yaw) * Math.cos(pitch), Math.sin(pitch), -Math.cos(yaw) * Math.cos(pitch));
  if (withFigure) {
    // Beside the model as seen from the camera
    const side = new THREE.Vector3(Math.cos(yaw), 0, Math.sin(yaw)), middle = box.getCenter(new THREE.Vector3());
    const reach = Math.abs(side.x) * size.x / 2 + Math.abs(side.z) * size.z / 2 + 1.6;
    const at = middle.clone().addScaledVector(side, reach);
    scene.add(figure(at.x, at.z));
    box.expandByPoint(new THREE.Vector3(at.x, 0, at.z).addScaledVector(side, 1)); box.expandByPoint(new THREE.Vector3(at.x, 5.3, at.z));
  }
  const step = big > 45 ? 10 : 1, span = Math.max(Math.ceil(big * 2 / step) * step, 12);
  const floor = new THREE.Mesh(new THREE.PlaneGeometry(span * 8, span * 8).rotateX(-Math.PI / 2), new THREE.MeshStandardMaterial({ color: color([.34, .35, .41]), roughness: 1 }));
  floor.position.y = -.02; floor.receiveShadow = true; scene.add(floor);
  const grid = new THREE.GridHelper(span * 2, span * 2 / step, color([.42, .43, .5]), color([.39, .4, .47])); scene.add(grid);

  const center = box.getCenter(new THREE.Vector3()), radius = box.getSize(new THREE.Vector3()).length() / 2;
  const fov = 24, camera = new THREE.PerspectiveCamera(fov, cw / ch, radius * .05, radius * 60);
  // Smallest distance at which all eight corners of the box stay inside the picture
  const forward = look.clone().negate(), right = new THREE.Vector3().crossVectors(forward, new THREE.Vector3(0, 1, 0)).normalize(), up = new THREE.Vector3().crossVectors(right, forward);
  const ty = Math.tan(THREE.MathUtils.degToRad(fov / 2)), tx = ty * cw / ch;
  let distance = 0;
  for (let i = 0; i < 8; i++) {
    const corner = new THREE.Vector3(i & 1 ? box.max.x : box.min.x, i & 2 ? box.max.y : box.min.y, i & 4 ? box.max.z : box.min.z).sub(center);
    distance = Math.max(distance, Math.abs(corner.dot(right)) / tx - corner.dot(forward), Math.abs(corner.dot(up)) / ty - corner.dot(forward));
  }
  distance *= item.zoom ?? 1.1;
  camera.position.copy(center).addScaledVector(look, distance); camera.lookAt(center);

  scene.add(new THREE.HemisphereLight(color([.62, .66, .82]), color([.34, .3, .36]), 1.9));
  const key = new THREE.DirectionalLight(color([1, .95, .88]), 3);
  const from = new THREE.Vector3().addScaledVector(right, -.75).addScaledVector(look, .75).add(new THREE.Vector3(0, 1.1, 0)).normalize();
  key.position.copy(center).addScaledVector(from, radius * 4); key.target.position.copy(center);
  const r = radius * 1.25; Object.assign(key.shadow.camera, { left: -r, right: r, top: r, bottom: -r, near: radius, far: radius * 8 });
  key.shadow.mapSize.set(1024, 1024); key.shadow.bias = -.0005; key.shadow.normalBias = radius * .004; key.castShadow = true;
  const rim = new THREE.DirectionalLight(color([.6, .72, 1]), 1.5);
  rim.position.copy(center).addScaledVector(look, -3).addScaledVector(right, 2).add(new THREE.Vector3(0, 2, 0)); rim.target.position.copy(center);
  scene.add(key, key.target, rim, rim.target);
  for (const l of Array.isArray(cell.lights) ? cell.lights.slice(0, 4) : []) { const p = new THREE.PointLight(color([l[3], l[4], l[5]]), l[6] * 20, l[7], 1.6); p.position.set(l[0], l[1], l[2]); scene.add(p); }
  return { scene, camera, cell };
}

class Cells extends Pass {
  constructor() { super(); this.needsSwap = false; this.clear = true; }
  render(gl, write, target) {
    const auto = gl.autoClear;
    gl.autoClear = false; gl.setRenderTarget(target); gl.setClearColor(color([.1, .1, .13]), 1); gl.clear();
    target.scissorTest = true;
    params.items.forEach((item, i) => {
      if (item.image) return;
      const view = stage(item);
      if (!view) return;
      const x = (i % columns) * cw, y = height - (Math.floor(i / columns) + 1) * ch;
      target.viewport.set(x + 1, y + 1, cw - 2, ch - 2); target.scissor.set(x + 1, y + 1, cw - 2, ch - 2);
      gl.setRenderTarget(target); gl.clearDepth(); gl.render(view.scene, view.camera);
      view.scene.traverse(o => { o.material?.dispose?.(); o.shadow?.map?.dispose?.(); });
    });
    target.scissorTest = false; target.viewport.set(0, 0, width, height); target.scissor.set(0, 0, width, height);
    gl.autoClear = auto;
  }
}
const buffer = new THREE.WebGLRenderTarget(width, height, { samples: 4, type: THREE.HalfFloatType });
const composer = new EffectComposer(renderer, buffer);
composer.addPass(new Cells());
composer.addPass(new UnrealBloomPass(new THREE.Vector2(width, height), params.bloom ?? .3, .45, .9));
composer.addPass(new OutputPass());
composer.render();

const pictures = [];
params.items.forEach((item, i) => {
  const box = document.createElement('div'), cell = !item.image && find(books[item.scene || 0], item);
  box.style.cssText = `position:absolute;left:${(i % columns) * cw}px;top:${Math.floor(i / columns) * ch}px;width:${cw}px;height:${ch}px;overflow:hidden`;
  if (item.image) {
    const picture = new Image(); picture.style.cssText = 'width:100%;height:100%;object-fit:contain;background:#1a1a20';
    pictures.push(new Promise(done => { picture.onload = picture.onerror = done; }));
    picture.src = '/local/' + encodeURIComponent(item.image); box.appendChild(picture);
  }
  const label = document.createElement('div'); label.style.cssText = 'position:absolute;left:0;top:0;padding:3px 7px;background:#000a;text-shadow:0 1px 2px #000;white-space:pre';
  label.textContent = item.label ?? (cell ? `${cell.name}  ${cell.group}\n${cell.size.map(v => v.toFixed(1)).join(' x ')}  ${cell.count} parts` : item.name + ' ?');
  box.appendChild(label); document.body.appendChild(box);
});
await Promise.all(pictures);
document.title = 'done';
