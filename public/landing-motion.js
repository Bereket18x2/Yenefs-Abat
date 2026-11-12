(function () {
  document.getElementById('year').textContent = new Date().getFullYear();
  const reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  const fineHover = window.matchMedia('(hover:hover) and (pointer:fine)').matches;

  function goDownload(e) { if (e) e.preventDefault(); alert('Coming soon to Google Play!'); }
  document.getElementById('btn-download').addEventListener('click', goDownload);
  document.getElementById('nav-download').addEventListener('click', goDownload);
  document.getElementById('mob-download').addEventListener('click', goDownload);

  // ── Preloader ──
  var pre = document.getElementById('preloader');
  var preloaderDismissed = false;
  function dismissPreloader() {
    if (preloaderDismissed) return;
    preloaderDismissed = true;
    pre.classList.add('hide');
    document.body.style.overflow = '';
    startEntrance();
  }
  if (reduceMotion) {
    pre.style.display = 'none';
    document.body.style.overflow = '';
  } else {
    document.body.style.overflow = 'hidden';
    window.addEventListener('load', function () { setTimeout(dismissPreloader, 700); });
    setTimeout(dismissPreloader, 2200); // safety fallback if load never fires quickly
  }

  // ── Mobile menu ──
  var burger = document.getElementById('navBurger');
  var menu = document.getElementById('mobileMenu');
  burger.addEventListener('click', function () {
    burger.classList.toggle('open');
    menu.classList.toggle('open');
  });
  menu.querySelectorAll('a').forEach(function (a) {
    a.addEventListener('click', function () { burger.classList.remove('open'); menu.classList.remove('open'); });
  });

  // ── Nav solid-on-scroll ──
  var nav = document.getElementById('siteNav');
  window.addEventListener('scroll', function () {
    nav.classList.toggle('solid', window.scrollY > 40);
  }, { passive: true });

  // ── Custom cursor ──
  if (fineHover && !reduceMotion) {
    document.body.classList.add('cursor-active');
    var dot = document.getElementById('cursorDot'), ring = document.getElementById('cursorRing');
    var dx = 0, dy = 0, rx = 0, ry = 0;
    window.addEventListener('mousemove', function (e) { dx = e.clientX; dy = e.clientY; }, { passive: true });
    (function loop() {
      rx += (dx - rx) * 0.18; ry += (dy - ry) * 0.18;
      dot.style.transform = 'translate(' + dx + 'px,' + dy + 'px) translate(-50%,-50%)';
      ring.style.transform = 'translate(' + rx + 'px,' + ry + 'px) translate(-50%,-50%)';
      requestAnimationFrame(loop);
    })();
    document.querySelectorAll('a, button, .magnetic, .feature-row').forEach(function (el) {
      el.addEventListener('mouseenter', function () { ring.classList.add('is-active'); });
      el.addEventListener('mouseleave', function () { ring.classList.remove('is-active'); });
    });
  }

  // ── Magnetic buttons ──
  if (fineHover && !reduceMotion && typeof gsap !== 'undefined') {
    document.querySelectorAll('.magnetic').forEach(function (el) {
      var moveX = gsap.quickTo(el, 'x', { duration: 0.5, ease: 'power3.out' });
      var moveY = gsap.quickTo(el, 'y', { duration: 0.5, ease: 'power3.out' });
      el.addEventListener('mousemove', function (e) {
        var r = el.getBoundingClientRect();
        moveX((e.clientX - r.left - r.width / 2) * 0.35);
        moveY((e.clientY - r.top - r.height / 2) * 0.35);
      });
      el.addEventListener('mouseleave', function () { moveX(0); moveY(0); });
    });
  }

  if (typeof gsap === 'undefined') return;
  gsap.registerPlugin(ScrollTrigger);

  // ── Hero scroll bridge for the Three.js scene ──
  window.__heroScrollProgress = 0;
  ScrollTrigger.create({
    trigger: '#hero', start: 'top top', end: 'bottom top', scrub: true,
    onUpdate: function (self) { window.__heroScrollProgress = self.progress; },
  });

  function startEntrance() {
    if (reduceMotion) return;
    var titleLines = document.querySelectorAll('#hero-title .line');
    titleLines.forEach(function (line) {
      var text = line.textContent;
      line.replaceChildren(...Array.from(text, function (ch) {
        const span = document.createElement('span');
        span.className = 'split-char';
        span.style.cssText = 'opacity:0;transform:translateY(110%) rotate(4deg);display:inline-block';
        span.textContent = ch;
        return span;
      }));
    });
    gsap.to('#hero-title .split-char', { opacity: 1, y: 0, rotate: 0, duration: 1, stagger: 0.035, ease: 'power4.out', delay: 0.1 });
    gsap.set('.hero .reveal-fade', { y: 14 });
    gsap.to('.hero-eyebrow', { opacity: 1, y: 0, duration: 0.7, ease: 'power2.out', delay: 0.05 });
    gsap.to('.hero .reveal-fade:not(.hero-eyebrow)', { opacity: 1, y: 0, duration: 0.9, stagger: 0.1, ease: 'power2.out', delay: 0.7 });
  }
  if (reduceMotion) {
    document.querySelectorAll('.reveal-fade').forEach(function (el) { el.style.opacity = 1; });
  }

  // ── Generic reveals ──
  gsap.utils.toArray('.reveal').forEach(function (el) {
    gsap.to(el, { opacity: 1, y: 0, duration: 1, ease: 'power3.out', scrollTrigger: { trigger: el, start: 'top 88%' } });
  });
  gsap.utils.toArray('.reveal-fade').forEach(function (el) {
    if (el.closest('.hero')) return; // handled by entrance timeline
    gsap.to(el, { opacity: 1, duration: 1.1, ease: 'power2.out', scrollTrigger: { trigger: el, start: 'top 90%' } });
  });

  // ── Feature rows ──
  gsap.to('#featureList .feature-row', {
    opacity: 1, y: 0, duration: 0.9, stagger: 0.09, ease: 'power3.out',
    scrollTrigger: { trigger: '#featureList', start: 'top 85%' },
  });

  // ── Preview list ──
  gsap.to('#previewList li', {
    opacity: 1, x: 0, duration: 0.7, stagger: 0.1, ease: 'power2.out',
    scrollTrigger: { trigger: '#previewList', start: 'top 88%' },
  });

  // ── About list ──
  gsap.to('#aboutList li', {
    opacity: 1, x: 0, duration: 0.7, stagger: 0.1, ease: 'power2.out',
    scrollTrigger: { trigger: '#aboutList', start: 'top 88%' },
  });

  // ── Phone parallax chips ──
  if (fineHover && !reduceMotion) {
    var stage = document.querySelector('.phone-stage');
    if (stage) {
      var chips = stage.querySelectorAll('.phone-chip');
      stage.addEventListener('mousemove', function (e) {
        var r = stage.getBoundingClientRect();
        var px = (e.clientX - r.left) / r.width - 0.5;
        var py = (e.clientY - r.top) / r.height - 0.5;
        chips.forEach(function (chip, i) {
          var f = (i + 1) * 10;
          gsap.to(chip, { x: px * f, y: py * f, duration: 0.6, ease: 'power2.out' });
        });
      });
      stage.addEventListener('mouseleave', function () {
        chips.forEach(function (chip) { gsap.to(chip, { x: 0, y: 0, duration: 0.8, ease: 'power3.out' }); });
      });
    }
  }


  // ── Marquee (paused on reduced motion) ──
  if (!reduceMotion) {
    gsap.to('#marqueeTrack', { xPercent: -50, duration: 22, ease: 'none', repeat: -1 });
  }
})();
