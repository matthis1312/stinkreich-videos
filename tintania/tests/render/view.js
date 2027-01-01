// The whole map from one or more cameras: { size, file, eye, target, fov, mood }
import * as THREE from 'three';
import { addParts, color, light, renderer } from '/paper.js';
const q = JSON.parse(decodeURIComponent(location.hash.slice(1)));
const data = await (await fetch('/file/' + encodeURIComponent(q.file))).json();
const r = renderer(...q.size);
document.body.style.margin = 0;
const scene = new THREE.Scene();
const eye = new THREE.Vector3(...q.eye), target = new THREE.Vector3(...q.target);
const mood = Object.assign({ top: [.36, .66, .96], low: [.86, .94, .98], fog: [.84, .92, .97], density: .00052 }, q.mood || data.mood || {});
scene.fog = new THREE.FogExp2(color(mood.fog), mood.density);
addParts(scene, data.parts);
const sky = new THREE.Mesh(new THREE.SphereGeometry(6000, 32, 24), new THREE.ShaderMaterial({ side: THREE.BackSide, depthWrite: false, fog: false, uniforms: { top: { value: color(mood.top) }, low: { value: color(mood.low) } },
  vertexShader: 'varying vec3 d;void main(){d=normalize(position);gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
  fragmentShader: 'varying vec3 d;uniform vec3 top;uniform vec3 low;void main(){float t=pow(clamp(normalize(d).y*1.5+.02,0.,1.),.6);gl_FragColor=vec4(mix(low,top,t),1.);\n#include <colorspace_fragment>\n}' }));
sky.position.copy(eye); scene.add(sky);
light(scene, eye.clone().lerp(target, q.shadowBias ?? .5), q.extent ?? 190, mood.light || {});
const camera = new THREE.PerspectiveCamera(q.fov ?? 62, q.size[0] / q.size[1], .5, 9000);
camera.position.copy(eye); camera.lookAt(target);
r.render(scene, camera);
document.title = 'done';
