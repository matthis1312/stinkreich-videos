// Preview renderer: approximates Roblox lighting closely enough to judge composition.
import * as THREE from 'three';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';

const params = JSON.parse(decodeURIComponent(location.hash.slice(1)));
const [width, height] = params.size;
const renderer = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
renderer.setSize(width, height);
renderer.shadowMap.enabled = params.shadows !== false;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
renderer.toneMapping = THREE.ACESFilmicToneMapping;

document.body.appendChild(renderer.domElement);
const scene = new THREE.Scene();
const data = await load(params.scene);
// The region's own night, translated into the units of this renderer
function regionAt([x, y, z]) {
  if (y < -120) return 'ForgottenDepths'; if (y > 330) return 'SkyKingdom';
  return x < -430 ? 'CelestialForest' : x > 430 ? 'VoidLands' : 'FallenKingdom';
}
const night = data.profiles?.[params.region || regionAt(params.target)];
renderer.toneMappingExposure = params.exposure ?? (night ? 0.86 * 2 ** night.Exposure : 1.25);
const scaled = (c, k) => c.map(v => v * k);
const L = Object.assign({
  fog: [0.36, 0.33, 0.55], fogDensity: 0.00085, ambient: [0.42, 0.4, 0.66], ambientPower: 1.15,
  key: [0.72, 0.74, 1.0], keyPower: 2.3, keyDir: [0.45, 0.62, 0.5], skyTop: [0.05, 0.05, 0.16], skyLow: [0.42, 0.3, 0.58],
}, params.light || {}, night ? {
  fog: scaled(night.AirColor, .8), fogDensity: night.Density * (night.Brightness ? .0027 : .0056), ambient: night.Outdoor, ambientPower: 1.9,
  key: night.Shift, keyPower: night.Brightness * .62, skyTop: night.Zenith, skyLow: scaled(night.Horizon, .8),
} : {});
const color = a => new THREE.Color().setRGB(a[0], a[1], a[2], THREE.SRGBColorSpace);
scene.fog = new THREE.FogExp2(color(L.fog), L.fogDensity);

async function load(url, kind) { const r = await fetch(url); return kind === 'bin' ? r.arrayBuffer() : r.json(); }

// --- geometry ------------------------------------------------------------
function wedgeGeometry() {
  // tall face at +Z, slope descending to -Z
  const v = [[-.5,-.5,-.5],[.5,-.5,-.5],[-.5,-.5,.5],[.5,-.5,.5],[-.5,.5,.5],[.5,.5,.5]];
  const faces = [[0,1,3],[0,3,2],[2,3,5],[2,5,4],[0,4,5],[0,5,1],[0,2,4],[1,5,3]];
  const position = [];
  for (const f of faces) for (const i of f) position.push(...v[i]);
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(position, 3));
  g.computeVertexNormals();
  return g;
}
const cylinder = new THREE.CylinderGeometry(.5, .5, 1, 20); cylinder.rotateZ(Math.PI / 2);
const shapes = [new THREE.BoxGeometry(1,1,1), wedgeGeometry(), cylinder, new THREE.SphereGeometry(.5, 18, 12)];

const PATTERN = `
float h31(vec3 p){p=fract(p*0.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float n3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),
mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z);}
float brick(vec2 p,vec2 s){p/=s;float r=floor(p.y);p.x+=mod(r,2.)*.5;vec2 f=fract(p);vec2 e=smoothstep(vec2(.0),vec2(.07,.12),f)*smoothstep(vec2(.0),vec2(.07,.12),1.-f);
return mix(.62,1.,e.x*e.y)*(0.86+0.24*h31(vec3(floor(p),3.)));}
`;
function standard(material, transparent) {
  const metal = ['Metal','CorrodedMetal','DiamondPlate','Foil'].includes(material);
  const m = new THREE.MeshStandardMaterial({ roughness: metal ? .42 : material === 'Marble' || material === 'Glass' ? .3 : .86, metalness: metal ? .55 : 0, transparent, opacity: 1 });
  const kind = { Brick: 1, Cobblestone: 2, RoofShingles: 3, ClayRoofTiles: 3, WoodPlanks: 4, Pavement: 1 }[material] || 0;
  m.onBeforeCompile = s => {
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 wPos;varying vec3 oPos;varying vec3 oNor;')
      .replace('#include <project_vertex>', `#include <project_vertex>
      vec4 wp4 = vec4(transformed,1.);
      #ifdef USE_INSTANCING
      wp4 = instanceMatrix*wp4; vec3 sc=vec3(length(instanceMatrix[0].xyz),length(instanceMatrix[1].xyz),length(instanceMatrix[2].xyz)); oPos=position*sc;
      #else
      oPos=position;
      #endif
      oNor=normal; wPos=(modelMatrix*wp4).xyz;`);
    s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nvarying vec3 wPos;varying vec3 oPos;varying vec3 oNor;\n' + PATTERN)
      .replace('#include <color_fragment>', `#include <color_fragment>
      float grain = n3(wPos*1.7)*.5+n3(wPos*.45)*.5; diffuseColor.rgb *= .76+.44*grain;
      vec3 an=abs(oNor); vec2 uv = an.y>.6 ? oPos.xz : (an.x>.6 ? oPos.zy : oPos.xy);
      ${kind === 1 ? 'diffuseColor.rgb*=brick(uv,vec2(3.4,1.5));' : ''}
      ${kind === 2 ? 'diffuseColor.rgb*=brick(uv+n3(wPos)*.6,vec2(2.1,1.7));' : ''}
      ${kind === 3 ? 'diffuseColor.rgb*=brick(uv,vec2(1.5,1.9))*.96;' : ''}
      ${kind === 4 ? 'diffuseColor.rgb*=.8+.24*smoothstep(0.,.1,fract(uv.x/1.3))*smoothstep(0.,.1,1.-fract(uv.x/1.3));' : ''}`);
  };
  return m;
}

if (!Array.isArray(data.lights)) data.lights = [];
const terrainMeta = params.terrain === false ? null : await load(params.scene + '.meta');
const eye = new THREE.Vector3(...params.eye), target = new THREE.Vector3(...params.target);
const groups = new Map();
for (const p of data.parts) {
  const key = p[0] + '|' + p[1] + '|' + (p[20] > 0.02 ? p[20].toFixed(1) : '0') + '|' + p[21];
  if (!groups.has(key)) groups.set(key, []);
  groups.get(key).push(p);
}
const matrix = new THREE.Matrix4(), tint = new THREE.Color();
for (const [key, list] of groups) {
  const [shape, mat, transparency, shadow] = key.split('|');
  const name = data.materials[mat], t = parseFloat(transparency);
  let material;
  if (name === 'Neon') material = new THREE.MeshBasicMaterial({ transparent: t > 0, opacity: 1 - t, toneMapped: true });
  else { material = standard(name, t > 0); material.opacity = 1 - t; if (t > 0) material.depthWrite = false; }
  const mesh = new THREE.InstancedMesh(shapes[shape], material, list.length);
  list.forEach((p, i) => {
    const s = shape === '2' ? [p[14], Math.min(p[15], p[16]), Math.min(p[15], p[16])] : [p[14], p[15], p[16]];
    matrix.set(p[5]*s[0], p[6]*s[1], p[7]*s[2], p[2], p[8]*s[0], p[9]*s[1], p[10]*s[2], p[3], p[11]*s[0], p[12]*s[1], p[13]*s[2], p[4], 0,0,0,1);
    mesh.setMatrixAt(i, matrix);
    tint.setRGB(p[17], p[18], p[19], THREE.SRGBColorSpace);
    if (name === 'Neon') tint.multiplyScalar(1.9);
    mesh.setColorAt(i, tint);
  });
  mesh.castShadow = shadow === '1' && name !== 'Neon' && t < 0.3;
  mesh.receiveShadow = name !== 'Neon';
  mesh.frustumCulled = false;
  scene.add(mesh);
}

// --- terrain -------------------------------------------------------------
function rock() { return standard('Rock', false); }
if (terrainMeta) {
  const raw = await load(params.scene + '.terrain', 'bin');
  const { x0, z0, step, w, h } = terrainMeta;
  const view = new DataView(raw);
  const position = new Float32Array(w * h * 3), colors = new Float32Array(w * h * 3), water = [];
  for (let r = 0; r < h; r++) for (let c = 0; c < w; c++) {
    const i = r * w + c, o = i * 12;
    let y = view.getFloat32(o, true); const level = view.getFloat32(o + 4, true);
    const x = x0 + c * step, z = z0 + r * step;
    const d = terrainMeta.descent, dd = Math.hypot(x - d[0], z - d[1]);
    if (dd < d[2]) y = d[4];
    position.set([x, y, z], i * 3);
    tint.setRGB(view.getUint8(o + 8) / 255, view.getUint8(o + 9) / 255, view.getUint8(o + 10) / 255, THREE.SRGBColorSpace);
    colors.set([tint.r, tint.g, tint.b], i * 3);
    if (level > -900 && level > y) water.push([x, level, z]);
  }
  const index = [];
  for (let r = 0; r < h - 1; r++) for (let c = 0; c < w - 1; c++) { const a = r * w + c; index.push(a, a + w, a + 1, a + 1, a + w, a + w + 1); }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.BufferAttribute(position, 3)); g.setAttribute('color', new THREE.BufferAttribute(colors, 3)); g.setIndex(index); g.computeVertexNormals();
  const m = rock(); m.vertexColors = true; m.side = THREE.DoubleSide;
  const mesh = new THREE.Mesh(g, m); mesh.receiveShadow = true; mesh.castShadow = true; mesh.frustumCulled = false; scene.add(mesh);
  if (water.length) {
    const wm = new THREE.InstancedMesh(new THREE.PlaneGeometry(step * 1.02, step * 1.02).rotateX(-Math.PI / 2), new THREE.MeshStandardMaterial({ color: color([0.1, 0.17, 0.34]), roughness: .12, metalness: .3, transparent: true, opacity: .82 }), water.length);
    water.forEach((p, i) => { matrix.makeTranslation(p[0], p[1], p[2]); wm.setMatrixAt(i, matrix); }); wm.frustumCulled = false; scene.add(wm);
  }
  const sheet = (n, m2, x, z, st, hs, col, flip) => {
    const pos = [], idx = [], map = new Int32Array(n * m2).fill(-1);
    for (let r = 0; r < m2; r++) for (let c = 0; c < n; c++) { const y = hs[r * n + c]; if (y !== false) { map[r * n + c] = pos.length / 3; pos.push(x + c * st, y, z + r * st); } }
    for (let r = 0; r < m2 - 1; r++) for (let c = 0; c < n - 1; c++) {
      const a = map[r*n+c], b = map[r*n+c+1], d = map[(r+1)*n+c], e = map[(r+1)*n+c+1];
      if (a>=0&&b>=0&&d>=0) idx.push(...(flip?[a,b,d]:[a,d,b])); if (b>=0&&d>=0&&e>=0) idx.push(...(flip?[b,e,d]:[b,d,e]));
    }
    if (!pos.length) return;
    const gg = new THREE.BufferGeometry(); gg.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); gg.setIndex(idx); gg.computeVertexNormals();
    const mm = rock(); mm.color = color(col); mm.side = THREE.DoubleSide; const q = new THREE.Mesh(gg, mm); q.castShadow = true; q.receiveShadow = true; q.frustumCulled = false; scene.add(q);
  };
  for (const isl of terrainMeta.islands) { sheet(isl.n, isl.n, isl.x, isl.z, 4, isl.top, [0.23, 0.48, 0.44]); sheet(isl.n, isl.n, isl.x, isl.z, 4, isl.bottom, [0.49, 0.54, 0.65], true); }
  const cv = terrainMeta.cave;
  sheet(cv.w, cv.h, cv.x, cv.z, cv.step, cv.floor, [0.31, 0.33, 0.44]); sheet(cv.w, cv.h, cv.x, cv.z, cv.step, cv.ceiling, [0.27, 0.29, 0.4], true);
  const lake = new THREE.Mesh(new THREE.CircleGeometry(cv.lake[3], 48).rotateX(-Math.PI / 2), new THREE.MeshStandardMaterial({ color: color([0.08, 0.2, 0.36]), roughness: .08, metalness: .4, transparent: true, opacity: .85 }));
  lake.position.set(cv.lake[0], cv.lake[1], cv.lake[2]); scene.add(lake);
}

// --- sky -----------------------------------------------------------------
if (params.sky !== false) {
  const sky = new THREE.Mesh(new THREE.SphereGeometry(9000, 48, 32), new THREE.ShaderMaterial({
    side: THREE.BackSide, depthWrite: false, fog: false, uniforms: { top: { value: color(L.skyTop) }, low: { value: color(L.skyLow) }, sun: { value: new THREE.Vector3(0, Math.sin(.37), -Math.cos(.37)) } },
    vertexShader: 'varying vec3 d;void main(){d=normalize(position);gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
    fragmentShader: `varying vec3 d;uniform vec3 top;uniform vec3 low;uniform vec3 sun;
    float h(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
    void main(){vec3 n=normalize(d);float t=pow(clamp(n.y*1.4+.06,0.,1.),.55);vec3 c=mix(low,top,t);
    vec3 cell=floor(n*220.);float s=h(cell);c+=vec3(.8,.85,1.)*step(.9965,s)*smoothstep(.05,.4,n.y)*(.3+.9*h(cell+7.));
    float a=acos(clamp(dot(n,sun),-1.,1.));float r=.113;
    float glow=exp(-max(a-r,0.)*13.)*.95+exp(-max(a-r,0.)*3.2)*.4;c+=vec3(.78,.42,1.)*glow*step(r,a);
    c+=vec3(1.,.86,1.)*exp(-pow((a-r)*150.,2.))*2.2; c=mix(c,vec3(.005,.004,.012),1.-smoothstep(r-.002,r+.001,a));
    gl_FragColor=vec4(c,1.);}` }));
  sky.position.copy(eye); scene.add(sky);
} else scene.background = color(params.background || [0.05, 0.05, 0.08]);

scene.add(new THREE.HemisphereLight(color(L.ambient), color([L.ambient[0]*.5, L.ambient[1]*.5, L.ambient[2]*.55]), L.ambientPower));
const key = new THREE.DirectionalLight(color(L.key), L.keyPower);
const focus = params.shadowCenter ? new THREE.Vector3(...params.shadowCenter) : eye.clone().lerp(target, 0.35);
key.position.copy(focus).add(new THREE.Vector3(...L.keyDir).normalize().multiplyScalar(900)); key.target.position.copy(focus);
const extent = params.shadowExtent ?? 260;
Object.assign(key.shadow.camera, { left: -extent, right: extent, top: extent, bottom: -extent, near: 10, far: 2400 });
key.shadow.mapSize.set(3072, 3072); key.shadow.bias = -0.0006; key.shadow.normalBias = 0.5; key.castShadow = true;
scene.add(key, key.target);
const middle = eye.clone().lerp(target, params.lightBias ?? 0.3);
const near = data.lights.map(l => [new THREE.Vector3(l[0], l[1], l[2]).distanceTo(middle), l]).sort((a, b) => a[0] - b[0]).slice(0, params.maxLights ?? 26);
for (const [, l] of near) { const p = new THREE.PointLight(color([l[3], l[4], l[5]]), l[6] * 190, l[7] * 1.5, 1.7); p.position.set(l[0], l[1], l[2]); scene.add(p); }

// Halos and borrowed light of Controllers/Glow, with the numbers of the High preset
if (data.glows) {
  const canvas = document.createElement('canvas'); canvas.width = canvas.height = 128; const g = canvas.getContext('2d');
  const r = g.createRadialGradient(64, 64, 0, 64, 64, 64); r.addColorStop(0, 'rgba(255,255,255,1)'); r.addColorStop(.25, 'rgba(255,255,255,.45)'); r.addColorStop(.6, 'rgba(255,255,255,.1)'); r.addColorStop(1, 'rgba(255,255,255,0)');
  g.fillStyle = r; g.fillRect(0, 0, 128, 128); const map = new THREE.CanvasTexture(canvas);
  const list = data.glows.map(q => ({ p: new THREE.Vector3(q[0], q[1], q[2]), c: color([q[3], q[4], q[5]]), size: q[6], lit: q[7] })).map(q => ({ ...q, d: q.p.distanceTo(eye) })).filter(q => q.d < 510).sort((a, b) => a.d / (a.size + 3) - b.d / (b.size + 3));
  for (const q of list.slice(0, 96)) {
    const sprite = new THREE.Sprite(new THREE.SpriteMaterial({ map, color: q.c, transparent: true, opacity: .34 - .18 * Math.min(q.c.r, q.c.g, q.c.b), blending: THREE.AdditiveBlending, depthWrite: false, fog: false }));
    sprite.scale.setScalar(q.size * 2); sprite.position.copy(q.p).add(eye.clone().sub(q.p).setLength(Math.min(q.size * .25, 2))); scene.add(sprite);
  }
  const used = [];
  for (const q of list) if (!q.lit && q.d < 110 && used.length < 14 && !used.some(u => u.p.distanceTo(q.p) < 13)) { used.push(q); const light = new THREE.PointLight(q.c, 260, (10 + q.size * 1.3) * 1.5, 1.7); light.position.copy(q.p); scene.add(light); }
}

// Warning zones and the quest light, as the game draws them: { p, r, fill, rim } and { p }
for (const z of params.zones || []) {
  const flat = (inner, outer, c, opacity) => { const q = new THREE.Mesh(new THREE.RingGeometry(inner, outer, 72).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ color: color(c.map(v => v / 255)).multiplyScalar(1.5), transparent: true, opacity, depthWrite: false, side: THREE.DoubleSide, fog: false })); q.position.set(...z.p); scene.add(q); };
  flat(0, z.r, z.fill, .14); flat(0, z.r * .65, z.fill, .38); flat(z.r * .965, z.r, z.rim, .9);
}
if (params.beacon) {
  const c = document.createElement('canvas'); c.width = 64; c.height = 256; const g = c.getContext('2d'); g.scale(1, 4);
  const r = g.createRadialGradient(32, 32, 0, 32, 32, 32); r.addColorStop(0, 'rgba(255,255,255,1)'); r.addColorStop(.4, 'rgba(255,255,255,.35)'); r.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = r; g.fillRect(0, 0, 64, 64);
  const b = params.beacon, at = new THREE.Vector3(...b.p), wide = Math.min(Math.max(at.distanceTo(eye) * .03, 7), 34);
  const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: new THREE.CanvasTexture(c), color: color([1, .808, .251]), transparent: true, opacity: .42, blending: THREE.AdditiveBlending, depthWrite: false, fog: false }));
  s.scale.set(wide, 214, 1); s.position.copy(at).add(new THREE.Vector3(0, 83, 0)); scene.add(s);
}

const camera = new THREE.PerspectiveCamera(params.fov ?? 60, width / height, 0.5, 20000);
camera.position.copy(eye); camera.lookAt(target);
const composer = new EffectComposer(renderer);
composer.addPass(new RenderPass(scene, camera));
composer.addPass(new UnrealBloomPass(new THREE.Vector2(width, height), params.bloom ?? (night ? 0.5 : 0.42), 0.7, 0.82));
composer.addPass(new OutputPass());
composer.render();
document.title = 'done';
