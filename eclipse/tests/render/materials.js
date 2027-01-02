// Shapes and surfaces shared by the world preview (viewer.js) and the model sheets (grid.js).
import * as THREE from 'three';

export const color = a => new THREE.Color().setRGB(a[0], a[1], a[2], THREE.SRGBColorSpace);
export async function load(url, kind) { const r = await fetch(url); return kind === 'bin' ? r.arrayBuffer() : r.json(); }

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
function cornerGeometry() {
  // full base, one peak above the corner (+X, -Z)
  const v = [[-.5,-.5,-.5],[.5,-.5,-.5],[.5,-.5,.5],[-.5,-.5,.5],[.5,.5,-.5]];
  const faces = [[0,1,2],[0,2,3],[1,4,2],[0,4,1],[3,4,0],[2,4,3]];
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(faces.flat().flatMap(i => v[i]), 3));
  g.computeVertexNormals();
  return g;
}
const cylinder = new THREE.CylinderGeometry(.5, .5, 1, 20); cylinder.rotateZ(Math.PI / 2);
export const shapes = [new THREE.BoxGeometry(1,1,1), wedgeGeometry(), cylinder, new THREE.SphereGeometry(.5, 18, 12), cornerGeometry()];

const PATTERN = `
float h31(vec3 p){p=fract(p*0.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float n3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),
mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z);}
float brick(vec2 p,vec2 s){p/=s;float r=floor(p.y);p.x+=mod(r,2.)*.5;vec2 f=fract(p);vec2 e=smoothstep(vec2(.0),vec2(.07,.12),f)*smoothstep(vec2(.0),vec2(.07,.12),1.-f);
return mix(.62,1.,e.x*e.y)*(0.86+0.24*h31(vec3(floor(p),3.)));}
float pebble(vec3 p){vec3 i=floor(p),f=fract(p);float a=9.,b=9.;
for(int x=-1;x<=1;x++)for(int y=-1;y<=1;y++)for(int z=-1;z<=1;z++){vec3 g=vec3(x,y,z);vec3 o=vec3(h31(i+g),h31(i+g+7.3),h31(i+g+3.1));
float d=length(g+o*.8+.1-f);if(d<a){b=a;a=d;}else if(d<b){b=d;}}
return .58+.6*smoothstep(0.,.34,b-a);}
float leafy(vec3 p){vec3 i=floor(p),f=fract(p);float a=9.;vec3 id=i;
for(int x=-1;x<=1;x++)for(int y=-1;y<=1;y++)for(int z=-1;z<=1;z++){vec3 g=vec3(x,y,z);vec3 o=vec3(h31(i+g),h31(i+g+7.3),h31(i+g+3.1));
float d=length((g+o*.8+.1-f)*vec3(1.,.6,1.));if(d<a){a=d;id=i+g;}}
return .76+.34*h31(id+1.7)+.1*smoothstep(.5,.1,a);}
`;
export function standard(material, transparent) {
  const metal = ['Metal','CorrodedMetal','DiamondPlate','Foil'].includes(material);
  const m = new THREE.MeshStandardMaterial({ roughness: metal ? .42 : material === 'Marble' || material === 'Glass' ? .3 : .86, metalness: metal ? .55 : 0, transparent, opacity: 1 });
  const kind = { Brick: 1, Cobblestone: 2, RoofShingles: 3, ClayRoofTiles: 3, WoodPlanks: 4, Pavement: 1, Pebble: 5, LeafyGrass: 6 }[material] || 0;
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
      ${kind === 4 ? 'diffuseColor.rgb*=.8+.24*smoothstep(0.,.1,fract(uv.x/1.3))*smoothstep(0.,.1,1.-fract(uv.x/1.3));' : ''}
      ${kind === 5 ? 'diffuseColor.rgb*=pebble(oPos*3.2);' : ''}
      ${kind === 6 ? 'diffuseColor.rgb*=leafy(oPos*2.4);' : ''}`);
  };
  // Without its own key every pattern would share the first shader that was compiled
  m.customProgramCacheKey = () => 'pattern' + kind;
  return m;
}

/* Turns part records into instanced meshes, one per shape, material and transparency.
   Record: shape, material, position, rotation (row by row), size, colour, transparency, shadow. */
export function addParts(scene, parts, materials) {
  const groups = new Map();
  for (const p of parts) {
    const key = p[0] + '|' + p[1] + '|' + (p[20] > 0.02 ? p[20].toFixed(1) : '0') + '|' + p[21];
    if (!groups.has(key)) groups.set(key, []);
    groups.get(key).push(p);
  }
  const matrix = new THREE.Matrix4(), tint = new THREE.Color();
  for (const [key, list] of groups) {
    const [shape, mat, transparency, shadow] = key.split('|');
    const name = materials[mat], t = parseFloat(transparency);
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
}
