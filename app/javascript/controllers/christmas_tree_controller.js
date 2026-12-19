import { Controller } from "@hotwired/stimulus"

// A 3D Christmas tree at the top of the home page, drawn with three.js and
// shown only in the holiday season (ApplicationHelper#christmas_season?).
// The tree grows tier by tier, then gets its ornaments, lights and star, and
// keeps turning slowly while snow falls.
//
// three.js is fetched only once the hero is on screen. The loop stops while
// the hero is off screen or the tab is hidden. People who ask for reduced
// motion get one still frame of the finished tree. Without WebGL the hero
// stays as it was.
const TIERS = 9
const FOV = 35
const TREE_HEIGHT = 4.6 // trunk foot to star tip, in world units
const WIDE = 1280 // matches Tailwind's xl, where the tree moves beside the headline
const HEADLINE = 896 // the headline's max width (max-w-4xl)

const GREENS = [0x1f5c3a, 0x2c7a4b, 0x3f9a5f, 0x184a30, 0x5aa86e]
const BULBS = [0xffd98a, 0xffd98a, 0xffe7b0, 0xffb347, 0xff7a7a]

const clamp = (x, lo = 0, hi = 1) => Math.min(Math.max(x, lo), hi)
const easeOut = (x) => 1 - (1 - clamp(x)) ** 3
const easeBack = (x) => {
  x = clamp(x)
  const c = 1.70158
  return 1 + (c + 1) * (x - 1) ** 3 + c * (x - 1) ** 2
}
const rgb = (hex) => [((hex >> 16) & 255) / 255, ((hex >> 8) & 255) / 255, (hex & 255) / 255]

export default class extends Controller {
  static targets = ["canvas"]

  connect() {
    this.reduceMotion = matchMedia("(prefers-reduced-motion: reduce)").matches
    this.observer = new IntersectionObserver(([entry]) => {
      this.visible = entry.isIntersecting
      if (this.visible) this.start()
    }, { rootMargin: "100px" })
    this.observer.observe(this.element)
    this.onVisibility = () => { if (!document.hidden && this.visible) this.start() }
    document.addEventListener("visibilitychange", this.onVisibility)
  }

  disconnect() {
    this.disposed = true
    this.observer?.disconnect()
    this.resizeObserver?.disconnect()
    document.removeEventListener("visibilitychange", this.onVisibility)
    cancelAnimationFrame(this.frameId)
    this.scene?.traverse((object) => {
      object.geometry?.dispose()
      ;[object.material].flat().forEach((material) => material?.dispose())
    })
    this.textures?.forEach((texture) => texture.dispose())
    this.renderer?.dispose()
  }

  async start() {
    if (this.running || this.failed || this.disposed) return
    if (!this.renderer) {
      if (this.loading) return
      this.loading = true
      try {
        this.THREE = await import("three")
        if (this.disposed) return
        this.build()
      } catch (error) {
        this.failed = true
        this.element.hidden = true
        console.warn("Christmas tree disabled:", error)
        return
      } finally {
        this.loading = false
      }
    }
    if (this.reduceMotion) return this.renderAt(60)
    this.running = true
    this.frameId = requestAnimationFrame(this.frame)
  }

  frame = (now) => {
    if (!this.visible || document.hidden || this.disposed) {
      this.running = false
      return
    }
    this.startedAt ??= now
    this.renderAt((now - this.startedAt) / 1000)
    this.frameId = requestAnimationFrame(this.frame)
  }

  // ---- scene ---------------------------------------------------------------

  build() {
    const T = this.THREE
    this.renderer = new T.WebGLRenderer({ canvas: this.canvasTarget, antialias: true, alpha: true, powerPreference: "low-power" })
    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 1.5))
    this.renderer.toneMapping = T.ACESFilmicToneMapping

    this.scene = new T.Scene()
    this.camera = new T.PerspectiveCamera(FOV, 1, 0.1, 100)
    this.tree = new T.Group()
    this.scene.add(this.tree)
    this.growing = []
    this.soft = this.spriteTexture([[0, 1], [0.25, 0.55], [1, 0]])
    this.disc = this.spriteTexture([[0, 1], [0.55, 0.9], [1, 0]])
    this.textures = [this.soft, this.disc]

    this.scene.add(new T.HemisphereLight(0xcfe8ff, 0x0b1d14, 1.4))
    const sun = new T.DirectionalLight(0xffffff, 2.2)
    sun.position.set(3, 6, 5)
    this.scene.add(sun)
    const warm = new T.PointLight(0xffc36b, 6, 7)
    warm.position.set(0, 2.2, 2.6)
    this.tree.add(warm)

    this.buildTiers()
    this.buildTrunk()
    this.buildGround()
    this.buildOrnaments()
    this.buildLights()
    this.buildStar()
    this.buildSparks()
    this.buildSnow()

    this.resizeObserver = new ResizeObserver(() => this.resize())
    this.resizeObserver.observe(this.element)
    this.resize()
  }

  // The tree's outline: tier i covers y from tiers[i].y to tiers[i].y + tiers[i].height.
  tierShape(i) {
    const f = i / (TIERS - 1)
    return { y: 0.55 + f * 2.85, radius: 1.6 * (1 - f) + 0.32, height: 1.15 - 0.4 * f }
  }

  // Radius of the tree's silhouette at height y.
  envelope(y) {
    let radius = 0
    for (let i = 0; i < TIERS; i++) {
      const tier = this.tierShape(i)
      const v = (tier.y + tier.height - y) / tier.height
      if (v >= 0 && v <= 1) radius = Math.max(radius, tier.radius * v)
    }
    return radius
  }

  buildTiers() {
    const T = this.THREE
    const material = new T.MeshStandardMaterial({ color: 0x143f28, roughness: 0.9, side: T.DoubleSide })
    for (let i = 0; i < TIERS; i++) {
      const { y, radius, height } = this.tierShape(i)
      const tier = new T.Group()
      tier.position.y = y

      const cone = new T.ConeGeometry(radius, height, 44, 4, true)
      cone.translate(0, height / 2, 0)
      const position = cone.attributes.position
      for (let k = 0; k < position.count; k++) {
        const px = position.getX(k), py = position.getY(k), pz = position.getZ(k)
        const angle = Math.atan2(pz, px)
        const rim = 1 - py / height // 1 at the bottom edge, 0 at the tip
        const ruffle = 1 + rim * (0.1 * Math.sin(angle * 13 + i) + 0.06 * Math.sin(angle * 29) + 0.06 * Math.random())
        position.setXYZ(k, px * ruffle, py - rim * rim * (0.08 + 0.1 * Math.random()), pz * ruffle)
      }
      cone.computeVertexNormals()
      tier.add(new T.Mesh(cone, material))
      tier.add(this.needles(radius, height))

      this.tree.add(tier)
      this.growing.push({ object: tier, delay: 0.2 + i * 0.2, duration: 0.9, ease: easeBack, size: 1 })
    }
  }

  // Fluffy needles: soft dots in a few greens, just outside the cone's surface.
  needles(radius, height) {
    const T = this.THREE
    const count = Math.round(1900 * radius + 500)
    const positions = new Float32Array(count * 3)
    const colors = new Float32Array(count * 3)
    const color = new T.Color()
    for (let k = 0; k < count; k++) {
      const v = Math.sqrt(Math.random())
      const angle = Math.random() * Math.PI * 2
      const r = radius * v * (0.86 + 0.26 * Math.random())
      positions.set([Math.cos(angle) * r, height * (1 - v) - 0.1 * v * v * Math.random(), Math.sin(angle) * r], k * 3)
      color.setHex(GREENS[k % GREENS.length]).multiplyScalar(0.55 + 0.6 * Math.random() * v)
      colors.set([color.r, color.g, color.b], k * 3)
    }
    const geometry = new T.BufferGeometry()
    geometry.setAttribute("position", new T.BufferAttribute(positions, 3))
    geometry.setAttribute("color", new T.BufferAttribute(colors, 3))
    const material = new T.PointsMaterial({ size: 0.11, map: this.disc, vertexColors: true, transparent: true, alphaTest: 0.3, depthWrite: false })
    return new T.Points(geometry, material)
  }

  buildTrunk() {
    const T = this.THREE
    const trunk = new T.Mesh(new T.CylinderGeometry(0.17, 0.26, 0.75, 16), new T.MeshStandardMaterial({ color: 0x5a3a22, roughness: 0.9 }))
    trunk.position.y = 0.36
    this.tree.add(trunk)
  }

  buildGround() {
    const T = this.THREE
    const ground = new T.Mesh(
      new T.PlaneGeometry(6, 6),
      new T.MeshBasicMaterial({ map: this.soft, color: 0xe8f2ff, transparent: true, opacity: 0.55, depthWrite: false })
    )
    ground.rotation.x = -Math.PI / 2
    ground.position.y = 0.01
    this.tree.add(ground)
  }

  buildOrnaments() {
    const T = this.THREE
    const sphere = new T.SphereGeometry(1, 20, 14)
    const materials = [
      new T.MeshStandardMaterial({ color: 0xc41a2e, metalness: 0.45, roughness: 0.22 }),
      new T.MeshStandardMaterial({ color: 0xe2ac3c, metalness: 0.8, roughness: 0.25 }),
      new T.MeshStandardMaterial({ color: 0xc41a2e, metalness: 0.45, roughness: 0.22 }),
      new T.MeshStandardMaterial({ color: 0xd9dde4, metalness: 0.9, roughness: 0.18 })
    ]
    const count = 46
    for (let k = 0; k < count; k++) {
      const y = 0.75 + (k / count) * 2.9 + 0.12 * Math.random()
      const angle = k * 2.399 + Math.random() * 0.4 // golden angle spreads them evenly
      const r = this.envelope(y) * 0.96 + 0.03
      const ball = new T.Mesh(sphere, materials[k % materials.length])
      ball.position.set(Math.cos(angle) * r, y - 0.05, Math.sin(angle) * r)
      this.tree.add(ball)
      const size = (0.075 + 0.04 * Math.random()) * (1.15 - y / 6)
      this.growing.push({ object: ball, delay: 2.1 + (k / count) * 1.6, duration: 0.45, ease: easeBack, size })
    }
  }

  // A garland of twinkling bulbs spiralling up the tree, switched on bottom to top.
  buildLights() {
    const T = this.THREE
    const count = 240
    const turns = 6.5
    const positions = new Float32Array(count * 3)
    this.bulbs = { count, order: new Float32Array(count), phase: new Float32Array(count) }
    const colors = new Float32Array(count * 3)
    for (let k = 0; k < count; k++) {
      const f = k / (count - 1)
      const y = 0.7 + f * 3.15
      const angle = f * turns * Math.PI * 2
      const r = this.envelope(y) + 0.04
      positions.set([Math.cos(angle) * r, y, Math.sin(angle) * r], k * 3)
      colors.set(rgb(BULBS[k % BULBS.length]), k * 3)
      this.bulbs.order[k] = f
      this.bulbs.phase[k] = Math.random() * Math.PI * 2
    }
    this.bulbs.points = this.glowPoints(positions, colors, 0.2, true)
    this.tree.add(this.bulbs.points)
  }

  buildStar() {
    const T = this.THREE
    const shape = new T.Shape()
    for (let k = 0; k <= 10; k++) {
      const r = k % 2 ? 0.13 : 0.3
      const a = Math.PI / 2 + (k * Math.PI) / 5
      k ? shape.lineTo(Math.cos(a) * r, Math.sin(a) * r) : shape.moveTo(Math.cos(a) * r, Math.sin(a) * r)
    }
    const geometry = new T.ExtrudeGeometry(shape, { depth: 0.06, bevelEnabled: true, bevelThickness: 0.03, bevelSize: 0.02, bevelSegments: 2 })
    geometry.center()
    const star = new T.Group()
    star.position.y = 4.25
    star.add(new T.Mesh(geometry, new T.MeshStandardMaterial({ color: 0xffd76a, emissive: 0xffa800, emissiveIntensity: 1.3, metalness: 0.5, roughness: 0.3 })))
    const halo = new T.Sprite(new T.SpriteMaterial({ map: this.soft, color: 0xffcf5a, transparent: true, opacity: 0.9, blending: T.AdditiveBlending, depthWrite: false }))
    halo.scale.setScalar(1.15)
    star.add(halo)
    this.star = star
    this.tree.add(star)
    this.growing.push({ object: star, delay: 4.0, duration: 0.8, ease: easeBack, size: 1 })
  }

  // Golden sparks drifting up and away from the star.
  buildSparks() {
    const count = 70
    this.sparks = {
      count,
      velocity: new Float32Array(count * 3),
      life: new Float32Array(count).map(() => -Math.random() * 2.2),
      points: this.glowPoints(new Float32Array(count * 3), new Float32Array(count * 3).fill(1).map((_, i) => rgb(0xffd27a)[i % 3]), 0.09, true)
    }
    this.sparks.points.geometry.attributes.aAlpha.array.fill(0)
    this.scene.add(this.sparks.points)
  }

  buildSnow() {
    const count = 420
    const positions = new Float32Array(count * 3)
    for (let k = 0; k < count * 3; k++) positions[k] = Math.random()
    this.snow = { count, speed: new Float32Array(count).map(() => 0.25 + Math.random() * 0.45), drift: new Float32Array(count).map(() => Math.random() * Math.PI * 2), placed: false }
    this.snow.points = this.glowPoints(positions, new Float32Array(count * 3).fill(1), 0.07, false)
    const alpha = this.snow.points.geometry.attributes.aAlpha
    for (let k = 0; k < count; k++) alpha.array[k] = 0.35 + 0.5 * Math.random()
    this.scene.add(this.snow.points)
  }

  // Round, soft points with per-point colour, size and opacity.
  glowPoints(positions, colors, size, additive) {
    const T = this.THREE
    const count = positions.length / 3
    const geometry = new T.BufferGeometry()
    geometry.setAttribute("position", new T.BufferAttribute(positions, 3))
    geometry.setAttribute("aColor", new T.BufferAttribute(colors, 3))
    geometry.setAttribute("aSize", new T.BufferAttribute(new Float32Array(count).fill(1), 1))
    geometry.setAttribute("aAlpha", new T.BufferAttribute(new Float32Array(count).fill(1), 1))
    const material = new T.ShaderMaterial({
      uniforms: { map: { value: this.soft }, scale: { value: 1 }, size: { value: size } },
      vertexShader: `
        uniform float scale; uniform float size;
        attribute vec3 aColor; attribute float aSize; attribute float aAlpha;
        varying vec3 vColor; varying float vAlpha;
        void main() {
          vec4 mv = modelViewMatrix * vec4(position, 1.0);
          vColor = aColor; vAlpha = aAlpha;
          gl_PointSize = size * aSize * scale / -mv.z;
          gl_Position = projectionMatrix * mv;
        }`,
      fragmentShader: `
        uniform sampler2D map;
        varying vec3 vColor; varying float vAlpha;
        void main() {
          float a = texture2D(map, gl_PointCoord).a * vAlpha;
          if (a < 0.01) discard;
          gl_FragColor = vec4(vColor, a);
        }`,
      transparent: true,
      depthWrite: false,
      blending: additive ? T.AdditiveBlending : T.NormalBlending,
      toneMapped: false
    })
    const points = new T.Points(geometry, material)
    points.frustumCulled = false
    return points
  }

  spriteTexture(stops) {
    const size = 64
    const canvas = document.createElement("canvas")
    canvas.width = canvas.height = size
    const context = canvas.getContext("2d")
    const gradient = context.createRadialGradient(size / 2, size / 2, 0, size / 2, size / 2, size / 2)
    stops.forEach(([at, alpha]) => gradient.addColorStop(at, `rgba(255,255,255,${alpha})`))
    context.fillStyle = gradient
    context.fillRect(0, 0, size, size)
    return new this.THREE.CanvasTexture(canvas)
  }

  // ---- layout --------------------------------------------------------------

  // Below xl the canvas is a band above the headline and the tree fills it.
  // From xl up the canvas sits behind the hero and the tree stands in the
  // gutter right of the headline, sized to fit there.
  resize() {
    const width = this.element.clientWidth
    const height = this.element.clientHeight
    if (!width || !height) return
    this.renderer.setSize(width, height, false)

    const wide = width >= WIDE
    const gutter = (width - HEADLINE) / 2
    const treePixels = wide ? Math.min(gutter * 1.1, height * 0.68) : height * 0.8
    const viewHeight = TREE_HEIGHT * (height / treePixels)
    const distance = viewHeight / 2 / Math.tan((FOV * Math.PI) / 360)
    const viewWidth = viewHeight * (width / height)

    this.camera.aspect = width / height
    this.camera.position.set(0, TREE_HEIGHT / 2 + 0.5, distance)
    this.camera.lookAt(0, TREE_HEIGHT / 2, 0)
    this.camera.updateProjectionMatrix()
    this.tree.position.x = wide ? ((width - gutter * 0.62) / width - 0.5) * viewWidth : 0
    this.view = { width: viewWidth, height: viewHeight, depth: Math.min(distance * 0.5, 6) }

    const scale = this.renderer.getDrawingBufferSize(new this.THREE.Vector2()).y / (2 * Math.tan((FOV * Math.PI) / 360))
    ;[this.bulbs, this.sparks, this.snow].forEach(({ points }) => { points.material.uniforms.scale.value = scale })
    this.placeSnow()
    if (!this.running) this.renderAt(this.lastTime ?? (this.reduceMotion ? 60 : 0))
  }

  placeSnow() {
    const { width, height, depth } = this.view
    const position = this.snow.points.geometry.attributes.position
    if (!this.snow.placed) {
      for (let k = 0; k < this.snow.count; k++) {
        position.setXYZ(k, (Math.random() - 0.5) * width, Math.random() * height - 0.5, (Math.random() - 0.5) * depth)
      }
      this.snow.placed = true
    }
    position.needsUpdate = true
  }

  // ---- animation -----------------------------------------------------------

  renderAt(time) {
    const delta = clamp(time - (this.lastTime ?? time), 0, 0.05)
    this.lastTime = time

    for (const item of this.growing) {
      const s = item.ease((time - item.delay) / item.duration)
      item.object.visible = s > 0
      item.object.scale.setScalar(Math.max(s, 1e-4) * item.size)
    }

    const angle = time * 0.22
    this.tree.rotation.y = angle
    this.star.rotation.y = -angle + 0.22 * Math.sin(time * 1.6)

    this.animateBulbs(time)
    this.animateSparks(time, delta)
    this.animateSnow(time, delta)
    this.renderer.render(this.scene, this.camera)
  }

  animateBulbs(time) {
    const reveal = easeOut((time - 2.0) / 2.6) * 1.05
    const { count, order, phase, points } = this.bulbs
    const alpha = points.geometry.attributes.aAlpha
    const size = points.geometry.attributes.aSize
    for (let k = 0; k < count; k++) {
      const on = clamp((reveal - order[k]) / 0.03)
      const twinkle = 0.6 + 0.4 * Math.sin(time * 3 + phase[k])
      alpha.array[k] = on * twinkle
      size.array[k] = on * (0.7 + 0.5 * twinkle)
    }
    alpha.needsUpdate = size.needsUpdate = true
  }

  animateSparks(time, delta) {
    const { count, velocity, life, points } = this.sparks
    const position = points.geometry.attributes.position
    const alpha = points.geometry.attributes.aAlpha
    const live = time > 4.4 && !this.reduceMotion
    // life < 0: seconds left before the spark first appears; 0..1: fading out.
    for (let k = 0; k < count && live; k++) {
      if (life[k] < 0) {
        life[k] += delta
        if (life[k] >= 0) this.spawnSpark(k)
      } else {
        life[k] -= delta / 2.2
        if (life[k] <= 0) this.spawnSpark(k)
        position.setXYZ(k,
          position.getX(k) + velocity[k * 3] * delta,
          position.getY(k) + velocity[k * 3 + 1] * delta,
          position.getZ(k) + velocity[k * 3 + 2] * delta)
      }
      alpha.array[k] = clamp(life[k]) * (0.6 + 0.4 * Math.sin(time * 9 + k))
    }
    position.needsUpdate = alpha.needsUpdate = true
  }

  spawnSpark(k) {
    const { velocity, life, points } = this.sparks
    const a = Math.random() * Math.PI * 2
    const speed = 0.15 + Math.random() * 0.35
    life[k] = 1
    velocity.set([Math.cos(a) * speed, 0.1 + Math.random() * 0.3, Math.sin(a) * speed * 0.5], k * 3)
    points.geometry.attributes.position.setXYZ(k, this.tree.position.x, this.star.position.y, 0)
  }

  animateSnow(time, delta) {
    const { width, height } = this.view
    const { count, speed, drift, points } = this.snow
    const position = points.geometry.attributes.position
    for (let k = 0; k < count; k++) {
      let y = position.getY(k) - speed[k] * delta
      let x = position.getX(k) + Math.sin(time * 0.7 + drift[k]) * 0.12 * delta
      if (y < -0.5) {
        y = height - 0.5
        x = (Math.random() - 0.5) * width
      }
      position.setXY(k, x, y)
    }
    position.needsUpdate = true
  }
}
