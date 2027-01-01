// Draws interface snapshots written by ui.luau in a browser and saves pictures.
//   node ui.mjs <snapshot.json> <out.png> [--bg picture.png] [--scale 1]
// FONTS points at a node_modules folder with the @fontsource packages, THREE_DIR at three.
import { createRequire } from 'node:module'
import fs from 'node:fs'
import path from 'node:path'
const require = createRequire(import.meta.url)
const { chromium } = require('playwright')

const args = process.argv.slice(2)
const option = (name, fallback) => {
  const index = args.indexOf(name)
  return index >= 0 ? args.splice(index, 2)[1] : fallback
}
const background = option('--bg')
const pixel = Number(option('--scale', '1'))
const fonts = process.env.FONTS
const three = process.env.THREE_DIR

// Height of a line relative to the em, which is what the engine's TextSize counts.
// "Guru" is the file behind the engine's Garamond; EB Garamond stands in for it here.
const LINE = { Guru: 1.25, SourceSansPro: 1.257, FredokaOne: 1.21, Nunito: 1.36 }
const FILES = {
  Guru: 'eb-garamond/files/eb-garamond-latin-',
  SourceSansPro: 'source-sans-pro/files/source-sans-pro-latin-',
  FredokaOne: 'fredoka-one/files/fredoka-one-latin-',
  Nunito: 'nunito/files/nunito-latin-',
}
let faces = ''
for (const [family, prefix] of Object.entries(FILES)) {
  for (const weight of [400, 500, 600, 700, 800]) {
    for (const style of ['normal', 'italic']) {
      const file = path.join(fonts, '@fontsource', `${prefix}${weight}-${style}.woff2`)
      if (fs.existsSync(file)) {
        faces += `@font-face{font-family:${family};font-weight:${weight};font-style:${style};src:url(data:font/woff2;base64,${fs.readFileSync(file).toString('base64')})}\n`
      }
    }
  }
}

const jobs = []
for (let index = 0; index < args.length; index += 2) jobs.push([args[index], args[index + 1]])

const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--allow-file-access-from-files'] })
for (const [input, output] of jobs) {
  const data = JSON.parse(fs.readFileSync(input))
  const page = await browser.newPage({ viewport: { width: Math.round(data.width), height: Math.round(data.height) }, deviceScaleFactor: pixel })
  page.on('pageerror', (error) => console.log('page error', error.message))
  await page.setContent(`<style>${faces}
    *{box-sizing:border-box;margin:0;padding:0}
    body{background:#241f38;overflow:hidden;width:${data.width}px;height:${data.height}px;position:relative}
    .n{position:absolute}
    .t{position:absolute;inset:0;display:flex;white-space:pre;overflow:visible}
  </style><body></body>`)
  if (background) {
    const image = `data:image/png;base64,${fs.readFileSync(background).toString('base64')}`
    await page.evaluate((src) => {
      document.body.style.background = `url(${src}) center/cover`
    }, image)
  }
  if (three) {
    const code = fs.readFileSync(path.join(three, 'build/three.module.js')).toString('base64')
    const core = path.join(three, 'build/three.core.js')
    if (fs.existsSync(core)) throw new Error('unexpected three build')
    await page.evaluate(async (source) => {
      window.THREE = await import(`data:text/javascript;base64,${source}`)
    }, code)
  }
  await page.evaluate((input) => {
    const { data, LINE } = input
    const list = (value) => (Array.isArray(value) ? value : []) // empty Lua tables arrive as {}
    const rgba = (c, clear) => `rgba(${c[0]},${c[1]},${c[2]},${Math.max(0, 1 - clear)})`
    const at = (keys, time, mix) => {
      for (let i = 1; i < keys.length; i++) {
        if (time <= keys[i][0]) {
          const [a, b] = [keys[i - 1], keys[i]]
          const span = Math.max(b[0] - a[0], 1e-6)
          return mix(a[1], b[1], Math.min(Math.max((time - a[0]) / span, 0), 1))
        }
      }
      return keys[keys.length - 1][1]
    }
    const mixNumber = (a, b, t) => a + (b - a) * t
    const mixColor = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t)
    const gradient = (g, base, clear, w, h) => {
      const times = new Set([0, 1])
      for (const key of g.colors) times.add(key[0])
      for (const key of g.clears) times.add(key[0])
      const stops = [...times].sort((a, b) => a - b).map((time) => {
        const tint = at(g.colors, time, mixColor)
        const c = base.map((v, i) => Math.round((v * tint[i]) / 255))
        const alpha = (1 - clear) * (1 - at(g.clears, time, mixNumber))
        return `rgba(${c.join(',')},${alpha}) ${time * 100}%`
      })
      if (g.kind === 'Radial') return `radial-gradient(closest-side, ${stops.join(',')})`
      if (g.kind === 'Conical') return `conic-gradient(from ${g.rotation + 90}deg, ${stops.join(',')})`
      return `linear-gradient(${g.rotation + 90}deg, ${stops.join(',')})`
    }
    const canvases = []
    const build = (node, parent) => {
      if (node.path) {
        const w = parent.w, h = parent.h
        const svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg')
        svg.setAttribute('style', `position:absolute;left:0;top:0;width:${w}px;height:${h}px;overflow:visible`)
        const shape = document.createElementNS('http://www.w3.org/2000/svg', 'path')
        // Cubic curves: the tangents are relative to their point
        const at = (p, i, from) => {
          const x = p[i] * w + p[i + 1] * node.scale, y = p[i + 2] * h + p[i + 3] * node.scale
          return from ? [from[0] + x, from[1] + y] : [x, y]
        }
        const list = node.closed ? [...node.path, node.path[0]] : node.path
        let d = ''
        list.forEach((p, i) => {
          const spot = at(p, 0)
          if (i === 0) { d = `M${spot}`; return }
          const before = list[i - 1]
          d += `C${at(before, 8, at(before, 0))} ${at(p, 4, spot)} ${spot}`
        })
        shape.setAttribute('d', d)
        shape.setAttribute('fill', 'none')
        shape.setAttribute('stroke', rgba(node.color, 0))
        shape.setAttribute('stroke-width', node.thickness * node.scale)
        shape.setAttribute('stroke-linejoin', 'round')
        svg.append(shape)
        return svg
      }
      const el = document.createElement('div')
      el.className = 'n'
      el.dataset.name = node.name
      let css = `left:${node.x}px;top:${node.y}px;width:${node.w}px;height:${node.h}px;`
      if (node.rotation) css += `transform:rotate(${node.rotation}deg);`
      if (node.radius) css += `border-radius:${node.radius}px;`
      if (node.opacity !== undefined) css += `opacity:${node.opacity};`
      if (node.class === 'CanvasGroup' && node.gradient) {
        const mask = gradient({ ...node.gradient, colors: [[0, [255, 255, 255]], [1, [255, 255, 255]]] }, [0, 0, 0], 0)
        css += `-webkit-mask-image:${mask};mask-image:${mask};`
      }
      el.style.cssText = css
      if (node.clear < 1) {
        const fill = document.createElement('div')
        fill.style.cssText = `position:absolute;inset:0;border-radius:${node.radius || 0}px;background:${node.gradient ? gradient(node.gradient, node.background, node.clear, node.w, node.h) : rgba(node.background, node.clear)}`
        el.append(fill)
      }
      for (const stroke of list(node.strokes)) {
        if (stroke.text) continue
        const t = stroke.thickness
        const ring = document.createElement('div')
        const radius = (node.radius || 0) + (node.radius ? t : 0)
        ring.style.cssText = `position:absolute;inset:${-t}px;border-radius:${radius}px;padding:${t}px;pointer-events:none;background:${stroke.gradient ? gradient(stroke.gradient, stroke.color, stroke.clear) : rgba(stroke.color, stroke.clear)};-webkit-mask:linear-gradient(#000 0 0) content-box,linear-gradient(#000 0 0);-webkit-mask-composite:xor;mask-composite:exclude`
        el.append(ring)
      }
      const holder = node.clip ? document.createElement('div') : el
      if (node.clip) {
        holder.style.cssText = `position:absolute;inset:0;overflow:hidden;border-radius:${node.radius || 0}px`
        el.append(holder)
      }
      if (node.viewport && window.THREE) {
        const canvas = document.createElement('canvas')
        canvas.style.cssText = `position:absolute;inset:0;width:100%;height:100%`
        holder.append(canvas)
        canvases.push([canvas, node])
      }
      if (node.text) {
        const t = node.text
        const em = t.size / (LINE[t.family] || 1.2)
        const label = document.createElement('div')
        label.className = 't'
        const jx = { Left: 'flex-start', Center: 'center', Right: 'flex-end' }[t.ax]
        const ay = { Top: 'flex-start', Center: 'center', Bottom: 'flex-end' }[t.ay]
        label.style.cssText += `;padding:0 ${t.right}px 0 ${t.left}px;justify-content:${jx};align-items:${ay};font-family:${t.family},sans-serif;font-weight:${t.weight};font-style:${t.italic ? 'italic' : 'normal'};font-size:${em}px;line-height:${t.size * t.line}px;color:${node.gradient && node.clear >= 1 ? rgba(t.color.map((v, i) => Math.round(v * node.gradient.colors[0][1][i] / 255)), t.clear) : rgba(t.color, t.clear)};white-space:${t.wrap ? 'pre-wrap' : 'pre'};text-align:${t.ax.toLowerCase()}`
        const span = document.createElement('span')
        if (t.wrap) span.style.width = '100%'
        if (t.cut) span.style.cssText += ';overflow:hidden;text-overflow:ellipsis;max-width:100%'
        if (t.rich) {
          span.innerHTML = t.value.replace(/<font ([^>]*)>/g, (_, attributes) => {
            const color = /color="([^"]+)"/.exec(attributes)
            const size = /size="([^"]+)"/.exec(attributes)
            return `<span style="${color ? `color:${color[1]};` : ''}${size ? `font-size:${size[1]}px` : ''}">`
          }).replace(/<\/font>/g, '</span>').replace(/\n/g, '<br>')
        } else span.textContent = t.value
        label.append(span)
        holder.append(label)
        const stroke = list(node.strokes).find((s) => s.text)
        if (stroke) span.style.textShadow = [[1, 0], [-1, 0], [0, 1], [0, -1], [0.7, 0.7], [-0.7, 0.7], [0.7, -0.7], [-0.7, -0.7]].map(([x, y]) => `${x * stroke.thickness}px ${y * stroke.thickness}px ${rgba(stroke.color, stroke.clear)}`).join(',')
      }
      if (node.image && node.image.id) {
        const box = document.createElement('div')
        box.style.cssText = `position:absolute;inset:0;border:1px dashed rgba(255,255,255,.4)`
        holder.append(box)
      }
      for (const child of list(node.children)) holder.append(build(child, node))
      return el
    }
    for (const gui of list(data.guis)) {
      const layer = document.createElement('div')
      layer.style.cssText = 'position:absolute;inset:0'
      layer.dataset.gui = gui.name
      for (const child of list(gui.children)) layer.append(build(child, { w: data.width, h: data.height }))
      document.body.append(layer)
    }
    const THREE = window.THREE
    for (const [canvas, node] of canvases) {
      const renderer = new THREE.WebGLRenderer({ canvas, alpha: true, antialias: true, preserveDrawingBuffer: true })
      renderer.setSize(node.w, node.h, false)
      const scene = new THREE.Scene()
      const view = node.viewport
      const rgb = (c) => new THREE.Color(c[0] / 255, c[1] / 255, c[2] / 255).convertSRGBToLinear()
      scene.add(new THREE.AmbientLight(rgb(view.ambient), 2.4))
      const sun = new THREE.DirectionalLight(rgb(view.light), 2.4)
      sun.position.set(0.6, 1, 0.7)
      scene.add(sun)
      const matrix = (c) => new THREE.Matrix4().set(c[3], c[4], c[5], c[0], c[6], c[7], c[8], c[1], c[9], c[10], c[11], c[2], 0, 0, 0, 1)
      for (const part of list(view.parts)) {
        let shape
        if (part.shape === 'Ball') shape = new THREE.SphereGeometry(0.5, 20, 14)
        else if (part.shape === 'Cylinder') { shape = new THREE.CylinderGeometry(0.5, 0.5, 1, 24); shape.rotateZ(Math.PI / 2) }
        else if (part.shape === 'Wedge') {
          shape = new THREE.BufferGeometry()
          const v = [[-.5, -.5, -.5], [.5, -.5, -.5], [.5, -.5, .5], [-.5, -.5, .5], [-.5, .5, .5], [.5, .5, .5]]
          const f = [[0, 1, 2], [0, 2, 3], [3, 2, 5], [3, 5, 4], [0, 4, 5], [0, 5, 1], [0, 3, 4], [1, 5, 2]]
          shape.setAttribute('position', new THREE.Float32BufferAttribute(f.flat().flatMap((i) => v[i]), 3))
          shape.computeVertexNormals()
        } else if (part.shape === 'CornerWedge') {
          shape = new THREE.BufferGeometry()
          const v = [[-.5, -.5, -.5], [.5, -.5, -.5], [.5, -.5, .5], [-.5, -.5, .5], [.5, .5, -.5]]
          const f = [[0, 1, 2], [0, 2, 3], [1, 4, 2], [0, 4, 1], [3, 4, 0], [2, 4, 3]]
          shape.setAttribute('position', new THREE.Float32BufferAttribute(f.flat().flatMap((i) => v[i]), 3))
          shape.computeVertexNormals()
        } else shape = new THREE.BoxGeometry(1, 1, 1)
        const material = part.neon ? new THREE.MeshBasicMaterial({ color: rgb(part.color) }) : new THREE.MeshStandardMaterial({ color: rgb(part.color), roughness: 0.55, metalness: 0.25, side: THREE.DoubleSide })
        material.transparent = part.clear > 0.02
        material.opacity = 1 - part.clear
        const mesh = new THREE.Mesh(shape, material)
        mesh.matrixAutoUpdate = false
        mesh.matrix.copy(matrix(part.cframe)).multiply(new THREE.Matrix4().makeScale(part.size[0], part.size[1], part.size[2]))
        scene.add(mesh)
      }
      const camera = new THREE.PerspectiveCamera(view.fov, node.w / node.h, 0.1, 500)
      camera.matrixAutoUpdate = false
      camera.matrix.copy(matrix(view.camera))
      camera.matrixWorldNeedsUpdate = true
      camera.updateMatrixWorld(true)
      camera.matrixWorld.copy(camera.matrix)
      camera.matrixWorldInverse.copy(camera.matrix).invert()
      renderer.render(scene, camera)
      const url = canvas.toDataURL()
      const image = new Image()
      image.src = url
      image.style.cssText = canvas.style.cssText
      canvas.replaceWith(image)
      renderer.dispose()
      renderer.forceContextLoss()
    }
  }, { data, LINE })
  await page.evaluate(() => document.fonts.ready)
  await page.waitForTimeout(120)
  await page.screenshot({ path: output })
  await page.close()
  console.log('wrote', output)
}
await browser.close()
