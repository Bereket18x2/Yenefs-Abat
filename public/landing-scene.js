// Everything below is wrapped in a try/catch around a *dynamic* import —
// a static `import … from 'three'` would throw before any of our code
// runs if the CDN is blocked/unreachable, which can't be caught. A failed
// dynamic import() is a normal rejected promise instead, so a blocked CDN,
// an unsupported browser, or any runtime error in scene setup all fall
// through to the same static CSS cross instead of leaving the hero blank.
(async function () {
  if (!window.__heroWebglOk) return; // fallback already shown above

  let THREE;
  try {
    THREE = await import('https://unpkg.com/three@0.160.0/build/three.module.js');
  } catch (err) {
    console.error('Hero 3D scene: three.js failed to load, showing static fallback.', err);
    document.getElementById('hero-canvas').style.display = 'none';
    document.getElementById('hero-fallback').classList.add('show');
    return;
  }

  try {

const canvas = document.getElementById('hero-canvas');
const reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
const isSmall = window.innerWidth < 768;
const isLowPower = (navigator.hardwareConcurrency || 4) <= 4;
const simplified = isSmall || isLowPower; // geometry/particle detail — performance concern
// Camera distance is a *framing* concern, kept separate from performance: a
// narrow phone and a low-power desktop need different distances even though
// both simplify geometry the same way.
function baseCameraZ() {
  const aspect = window.innerWidth / window.innerHeight;
  if (aspect < 0.6) return 7.3;   // tall phones — bring the cross closer so it reads at full presence
  if (aspect < 0.9) return 7.8;   // phones/small tablets, portrait
  return isLowPower ? 8.6 : 7.4;  // normal desktop/laptop, or a low-power machine at any width
}

const scene = new THREE.Scene();
scene.fog = new THREE.FogExp2(0x0a0f26, 0.05);

const camera = new THREE.PerspectiveCamera(45, window.innerWidth / window.innerHeight, 0.1, 100);
camera.position.set(0.6, 0.1, baseCameraZ());

const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: true });
renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, simplified ? 1.5 : 2));
renderer.setSize(window.innerWidth, window.innerHeight);
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.1;

// ── Lighting ──
scene.add(new THREE.AmbientLight(0x4a3a20, 0.55));
const key = new THREE.PointLight(0xffe3a8, 260, 32);
key.position.set(4, 5, 6);
scene.add(key);
const rim = new THREE.PointLight(0xc9a84c, 170, 32);
rim.position.set(-5, -3, -3);
scene.add(rim);
const fill = new THREE.PointLight(0xfff3d8, 50, 32);
fill.position.set(0, -4, 5);
scene.add(fill);

// ── Glow sprite behind the cross (cheap fake-bloom, no postprocessing) ──
function makeGlowTexture() {
  const size = 256;
  const c = document.createElement('canvas');
  c.width = c.height = size;
  const ctx = c.getContext('2d');
  const g = ctx.createRadialGradient(size/2, size/2, 0, size/2, size/2, size/2);
  g.addColorStop(0, 'rgba(239,212,143,0.9)');
  g.addColorStop(0.4, 'rgba(201,168,76,0.35)');
  g.addColorStop(1, 'rgba(201,168,76,0)');
  ctx.fillStyle = g;
  ctx.fillRect(0, 0, size, size);
  return new THREE.CanvasTexture(c);
}
const glowSprite = new THREE.Sprite(new THREE.SpriteMaterial({ map: makeGlowTexture(), transparent: true, depthWrite: false, blending: THREE.AdditiveBlending }));
glowSprite.scale.set(7, 7, 1);
glowSprite.position.set(0, 0, -1.4);
scene.add(glowSprite);

// ── Ethiopian cross geometry — slender shaft, flared/forked "pattee"
// arms, and the loop atop the upper arm traditional to EOTC hand and
// processional crosses (used for the ribbon/handle attachment). ──
function buildCrossShape() {
  const a = 0.17, L = 1.42; // slimmer shaft, taller arms than a Latin cross
  const armPts = [
    [a, a], [a, L], [0.38, L],
    [0.24, L + 0.3], [0, L + 0.12], [-0.24, L + 0.3],
    [-0.38, L], [-a, L], [-a, a],
  ];
  const shape = new THREE.Shape();
  let first = true;
  for (let r = 0; r < 4; r++) {
    const ang = r * Math.PI / 2;
    const cos = Math.cos(ang), sin = Math.sin(ang);
    for (const [x, y] of armPts) {
      const rx = x * cos - y * sin;
      const ry = x * sin + y * cos;
      if (first) { shape.moveTo(rx, ry); first = false; }
      else shape.lineTo(rx, ry);
    }
  }
  shape.closePath();
  return shape;
}

const crossGeo = new THREE.ExtrudeGeometry(buildCrossShape(), {
  depth: 0.3, bevelEnabled: true, bevelThickness: 0.05, bevelSize: 0.04, bevelSegments: simplified ? 2 : 4, curveSegments: simplified ? 8 : 16,
});
crossGeo.translate(0, -0.55, 0); // shift down so the top loop has room above

const crossMat = new THREE.MeshStandardMaterial({
  color: 0xD9B563, metalness: 1, roughness: 0.22, emissive: 0x4a3510, emissiveIntensity: 0.35,
});
const crossBody = new THREE.Mesh(crossGeo, crossMat);

// Loop / halo ring above the top arm — the EOTC hand-cross handle motif
const loop = new THREE.Mesh(new THREE.TorusGeometry(0.3, 0.06, simplified ? 8 : 14, simplified ? 16 : 28), crossMat);
loop.position.set(0, 1.42, 0);

// Soft nimbus halo behind the cross — flat, additive, independently rotating
const halo = new THREE.Mesh(
  new THREE.RingGeometry(1.5, 1.56, simplified ? 24 : 48),
  new THREE.MeshBasicMaterial({ color: 0xFFE3A3, transparent: true, opacity: 0.28, side: THREE.DoubleSide, blending: THREE.AdditiveBlending, depthWrite: false })
);
halo.position.set(0, 0.15, -0.5);

// `cross` is the group the animate loop below rotates/positions as one unit
const cross = new THREE.Group();
cross.add(crossBody, loop, halo);
scene.add(cross);

// ── Floating glass panel (depth companion element, core Three.js only) ──
let glassPanel = null;
if (!simplified) {
  const panelGeo = new THREE.PlaneGeometry(1.6, 2.1);
  const panelMat = new THREE.MeshPhysicalMaterial({
    color: 0xffffff, transmission: 1, thickness: 0.4, roughness: 0.15,
    metalness: 0, ior: 1.3, transparent: true, opacity: 0.35,
  });
  glassPanel = new THREE.Mesh(panelGeo, panelMat);
  glassPanel.position.set(-2.4, -0.3, -1.6);
  glassPanel.rotation.set(0.1, 0.5, 0.06);
  scene.add(glassPanel);
}

// ── Floating embers / incense particles — two depth layers ──
function makeParticleLayer(count, spread, size, opacity, speedMin, speedMax) {
  const positions = new Float32Array(count * 3);
  const speeds = new Float32Array(count);
  for (let i = 0; i < count; i++) {
    positions[i * 3] = (Math.random() - 0.5) * spread;
    positions[i * 3 + 1] = (Math.random() - 0.5) * 10;
    positions[i * 3 + 2] = (Math.random() - 0.5) * spread * 0.7;
    speeds[i] = speedMin + Math.random() * (speedMax - speedMin);
  }
  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.BufferAttribute(positions, 3));
  const mat = new THREE.PointsMaterial({ color: 0xE3C878, size, transparent: true, opacity, blending: THREE.AdditiveBlending, depthWrite: false });
  const pts = new THREE.Points(geo, mat);
  scene.add(pts);
  return { pts, geo, speeds, count };
}
const backLayer = makeParticleLayer(simplified ? 60 : 200, 16, 0.02, 0.28, 0.08, 0.18);
const frontLayer = makeParticleLayer(simplified ? 60 : 180, 11, 0.032, 0.6, 0.18, 0.4);

// ── Mouse parallax ──
let mouseX = 0, mouseY = 0, targetX = 0, targetY = 0;
window.addEventListener('mousemove', (e) => {
  mouseX = (e.clientX / window.innerWidth - 0.5) * 2;
  mouseY = (e.clientY / window.innerHeight - 0.5) * 2;
}, { passive: true });

let currentBaseZ = baseCameraZ();
function onResize() {
  camera.aspect = window.innerWidth / window.innerHeight;
  camera.updateProjectionMatrix();
  renderer.setSize(window.innerWidth, window.innerHeight);
  currentBaseZ = baseCameraZ(); // re-frame on orientation change / window resize
}
window.addEventListener('resize', onResize);

function tickParticles(layer, dt) {
  const arr = layer.geo.attributes.position.array;
  for (let i = 0; i < layer.count; i++) {
    let y = arr[i * 3 + 1] + layer.speeds[i] * dt * 1.4;
    if (y > 5.5) y = -5.5;
    arr[i * 3 + 1] = y;
  }
  layer.geo.attributes.position.needsUpdate = true;
}

const clock = new THREE.Clock();
function animate() {
  const t = clock.getElapsedTime();
  const dt = Math.min(clock.getDelta(), 0.05) * 60;
  requestAnimationFrame(animate);

  const scrollProgress = window.__heroScrollProgress || 0; // 0 (top) → 1 (scrolled past hero)

  cross.rotation.y = t * 0.26 + scrollProgress * 1.4;
  cross.rotation.x = Math.sin(t * 0.32) * 0.12;
  cross.position.y = -scrollProgress * 0.9;
  const s = 1 - scrollProgress * 0.18;
  cross.scale.set(s, s, s);
  halo.rotation.z = -t * 0.08; // the nimbus drifts independently of the cross itself

  glowSprite.position.copy(cross.position);
  glowSprite.material.opacity = Math.max(0, 1 - scrollProgress * 1.3);

  if (glassPanel) {
    glassPanel.rotation.y = 0.5 + Math.sin(t * 0.2) * 0.08;
    glassPanel.position.y = -0.3 + Math.sin(t * 0.4) * 0.15 - scrollProgress * 0.6;
  }

  targetX += (mouseX - targetX) * 0.045;
  targetY += (mouseY - targetY) * 0.045;
  camera.position.x = 0.6 + targetX * 0.85;
  camera.position.y = 0.1 - targetY * 0.45;
  camera.position.z = currentBaseZ + scrollProgress * 2.2;
  camera.lookAt(0, -scrollProgress * 0.9, 0);

  tickParticles(backLayer, dt);
  tickParticles(frontLayer, dt);

  renderer.render(scene, camera);
}

if (reduceMotion) {
  renderer.render(scene, camera);
} else {
  animate();
}

  } catch (err) {
    console.error('Hero 3D scene: setup failed, showing static fallback.', err);
    document.getElementById('hero-canvas').style.display = 'none';
    document.getElementById('hero-fallback').classList.add('show');
  }
})();
