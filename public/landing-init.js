// Check WebGL support before even attempting to load Three.js — no point
// fetching a 3D library over a CDN a browser can't render anything with.
(function () {
  function hasWebGL() {
    try {
      var c = document.createElement('canvas');
      return !!(window.WebGLRenderingContext && (c.getContext('webgl') || c.getContext('experimental-webgl')));
    } catch (e) { return false; }
  }
  window.__heroWebglOk = hasWebGL();
  if (!window.__heroWebglOk) {
    document.getElementById('hero-canvas').style.display = 'none';
    document.getElementById('hero-fallback').classList.add('show');
  }
})();
