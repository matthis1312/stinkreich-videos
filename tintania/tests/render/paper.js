// Draws paper models the way the game roughly looks: flat colours, soft sun, clear sky.
import * as THREE from 'three';

export const color = a => new THREE.Color().setRGB(a[0], a[1], a[2], THREE.SRGBColorSpace);

function wedge() {
  // tall side at +Z, slope falls towards -Z
  const v = [[-.5,-.5,-.5],[.5,-.5,-.5],[-.5,-.5,.5],[.5,-.5,.5],[-.5,.5,.5],[.5,.5,.5]];
  const faces = [[0,1,3],[0,3,2],[2,3,5],[2,5,4],[0,4,5],[0,5,1],[0,2,4],[1,5,3]];
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(faces.flat().flatMap(i => v[i]), 3));
  g.computeVertexNormals();
  return g;
}
function corner() {
  const v = [[-.5,-.5,-.5],[.5,-.5,-.5],[.5,-.5,.5],[-.5,-.5,.5],[.5,.5,-.5]];
  const faces = [[0,1,2],[0,2,3],[1,4,2],[0,4,1],[3,4,0],[2,4,3]];
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(faces.flat().flatMap(i => v[i]), 3));
  g.computeVertexNormals();
  return g;
}
const cylinder = new THREE.CylinderGeometry(.5, .5, 1, 28); cylinder.rotateZ(Math.PI / 2);
const shapes = [new THREE.BoxGeometry(1, 1, 1), wedge(), cylinder, new THREE.SphereGeometry(.5, 20, 14), corner()];

export function addParts(scene, parts) {
  const groups = new Map();
  for (const p of parts) {
    const key = [p[0], p[19] > .02 ? p[19].toFixed(1) : '0', p[20], p[21]].join('|');
    if (!groups.has(key)) groups.set(key, []);
    groups.get(key).push(p);
  }
  const m = new THREE.Matrix4();
  for (const [key, list] of groups) {
    const [shape, clear, shadow, neon] = key.split('|').map(Number);
    const material = neon ? new THREE.MeshBasicMaterial({ toneMapped: false }) : new THREE.MeshStandardMaterial({ roughness: .92, metalness: 0 });
    if (clear > 0) Object.assign(material, { transparent: true, opacity: 1 - clear, depthWrite: false });
    const mesh = new THREE.InstancedMesh(shapes[shape], material, list.length);
    list.forEach((p, i) => {
      const [, x, y, z, a, b, c, d, e, f, g, h, j, sx, sy, sz] = p;
      m.set(a * sx, b * sy, c * sz, x, d * sx, e * sy, f * sz, y, g * sx, h * sy, j * sz, z, 0, 0, 0, 1);
      mesh.setMatrixAt(i, m);
      mesh.setColorAt(i, color([p[16], p[17], p[18]]));
    });
    mesh.castShadow = !!shadow && !clear; mesh.receiveShadow = !neon; mesh.frustumCulled = false;
    scene.add(mesh);
  }
}

export function light(scene, focus, extent, options = {}) {
  scene.add(new THREE.HemisphereLight(color(options.sky || [.93, .95, 1]), color(options.ground || [.72, .68, .66]), options.ambient ?? 2.05));
  const sun = new THREE.DirectionalLight(color(options.sun || [1, .96, .88]), options.power ?? 2.35);
  const dir = new THREE.Vector3(...(options.direction || [-.5, .95, .55])).normalize();
  sun.position.copy(focus).addScaledVector(dir, 900); sun.target.position.copy(focus);
  Object.assign(sun.shadow.camera, { left: -extent, right: extent, top: extent, bottom: -extent, near: 10, far: 2200 });
  sun.shadow.mapSize.set(4096, 4096); sun.shadow.bias = -.0005; sun.shadow.normalBias = Math.min(.35, extent / 300); sun.castShadow = true;
  scene.add(sun, sun.target);
}

export function renderer(width, height) {
  const r = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
  r.setSize(width, height); r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFSoftShadowMap;
  r.toneMapping = THREE.NoToneMapping; r.toneMappingExposure = 1;
  document.body.appendChild(r.domElement);
  return r;
}
