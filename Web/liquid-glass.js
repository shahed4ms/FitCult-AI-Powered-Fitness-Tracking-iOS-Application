/* Fit Cult Liquid Glass. Load as a classic script, then call createLiquidGlass(area, options). */
(function (global) {
  'use strict';

  const limit = 12;
  let instances = 0;
  const defaults = { rimWidth: 38, bend: 1.4, dispersion: 0.22, zoom: 1.06, highlight: 0.9, image: null };
  const vertex = [
    '#version 300 es',
    'void main() {',
    '  vec2 p = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2));',
    '  gl_Position = vec4(p * 2.0 - 1.0, 0.0, 1.0);',
    '}'
  ].join(String.fromCharCode(10));
  const fragment = [
    '#version 300 es',
    'precision highp float;',
    'uniform vec2 size, pointer, photoSize;',
    'uniform float dpr, time, rim, bend, dispersion, zoom, shine;',
    'uniform int count, useImage;',
    'uniform vec4 boxes[12], radiusX[12], radiusY[12];',
    'uniform sampler2D photo;',
    'out vec4 pixel;',
    'float distanceToGlass(vec2 p, int i, bool rounded) {',
    '  vec4 box = boxes[i];',
    '  vec2 halfSize = box.zw * .5;',
    '  vec2 delta = p - box.xy;',
    '  vec2 q = abs(delta) - halfSize;',
    '  int corner = delta.y < 0.0 ? (delta.x < 0.0 ? 0 : 1) : (delta.x < 0.0 ? 3 : 2);',
    '  vec2 radius = vec2(radiusX[i][corner], radiusY[i][corner]);',
    '  if (rounded) radius = min(halfSize, radius + vec2(4.0));',
    '  vec2 offset = q + radius;',
    '  if (radius.x > .001 && radius.y > .001 && offset.x > 0.0 && offset.y > 0.0) {',
    '    vec2 ellipse = offset / radius;',
    '    return (length(ellipse) - 1.0) * length(ellipse) / max(length(ellipse / radius), .0001);',
    '  }',
    '  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);',
    '}',
    'vec3 background(vec2 p) {',
    '  if (useImage == 1) {',
    '    float cover = max(size.x / photoSize.x, size.y / photoSize.y);',
    '    vec2 uv = (p - size * .5) / (photoSize * cover) + .5;',
    '    return texture(photo, uv).rgb;',
    '  }',
    '  vec2 uv = p / size;',
    '  vec2 a = vec2(.24 + .16 * sin(time * .42), .28 + .12 * cos(time * .31));',
    '  vec2 b = vec2(.76 + .12 * cos(time * .34), .68 + .15 * sin(time * .29));',
    '  float violet = exp(-6.7 * dot(uv - a, uv - a));',
    '  float indigo = exp(-10.0 * dot(uv - b, uv - b));',
    '  float ribbon = sin(11.0 * uv.x + 7.0 * uv.y + time * .38) * .5 + .5;',
    '  return vec3(.039, .030, .073) + violet * vec3(.35, .19, .65)',
    '       + indigo * vec3(.16, .30, .64) + ribbon * vec3(.045, .039, .09);',
    '}',
    'void main() {',
    '  vec2 p = vec2(gl_FragCoord.x, size.y * dpr - gl_FragCoord.y) / dpr;',
    '  float nearest = 1e7;',
    '  float shadow = 0.0;',
    '  int selected = 0;',
    '  for (int i = 0; i < 12; ++i) {',
    '    if (i >= count) break;',
    '    float d = distanceToGlass(p, i, false);',
    '    if (d < nearest) { nearest = d; selected = i; }',
    '    float s = max(0.0, distanceToGlass(p - vec2(0.0, 6.0), i, false));',
    '    shadow = max(shadow, .30 * exp(-s * s / 132.0));',
    '  }',
    '  vec3 original = background(p) * (1.0 - shadow);',
    '  if (nearest >= .5 || count == 0) { pixel = vec4(original, 1.0); return; }',
    '  vec2 e = vec2(.7, 0.0);',
    '  vec2 gradient = vec2(',
    '    distanceToGlass(p + e, selected, true) - distanceToGlass(p - e, selected, true),',
    '    distanceToGlass(p + e.yx, selected, true) - distanceToGlass(p - e.yx, selected, true));',
    '  vec2 normal = gradient / max(length(gradient), .0001);',
    '  float t = clamp(-nearest / rim, 0.0, 1.0);',
    '  float m = 1.0 - sqrt(max(0.0, 1.0 - (1.0 - t) * (1.0 - t)));',
    '  vec2 centre = boxes[selected].xy;',
    '  vec2 base = centre + (p - centre) / zoom;',
    '  vec2 offset = -normal * m * rim * bend;',
    '  vec3 col = vec3(background(base + offset * (1.0 - dispersion)).r,',
    '                  background(base + offset).g,',
    '                  background(base + offset * (1.0 + dispersion)).b);',
    '  col -= max(col - .58, 0.0) * .7;',
    '  vec2 direction = pointer - p;',
    '  float alignment = dot(normal, direction / max(length(direction), .0001));',
    '  float edge = exp(-max(0.0, -nearest) * .88);',
    '  col += edge * shine * (.11 + .63 * pow(max(alignment, 0.0), 5.0)',
    '                               + .22 * pow(max(-alignment, 0.0), 5.0));',
    '  pixel = vec4(mix(original, col, 1.0 - smoothstep(-.5, .5, nearest)), 1.0);',
    '}'
  ].join(String.fromCharCode(10));

  function makePipeline(gl) {
    const program = gl.createProgram();
    const shaders = [];
    let vao;
    let texture;
    try {
      for (const [type, source] of [[gl.VERTEX_SHADER, vertex], [gl.FRAGMENT_SHADER, fragment]]) {
        const shader = gl.createShader(type);
        shaders.push(shader);
        gl.shaderSource(shader, source);
        gl.compileShader(shader);
        if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(shader));
        gl.attachShader(program, shader);
      }
      gl.linkProgram(program);
      if (!gl.getProgramParameter(program, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(program));
      gl.useProgram(program);
      vao = gl.createVertexArray();
      gl.bindVertexArray(vao);
      texture = gl.createTexture();
      gl.activeTexture(gl.TEXTURE0);
      gl.bindTexture(gl.TEXTURE_2D, texture);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
      gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, 1, 1, 0, gl.RGBA, gl.UNSIGNED_BYTE, new Uint8Array([0, 0, 0, 255]));
      const names = ['size', 'pointer', 'photoSize', 'dpr', 'time', 'rim', 'bend', 'dispersion', 'zoom',
        'shine', 'count', 'useImage', 'photo', 'boxes[0]', 'radiusX[0]', 'radiusY[0]'];
      const uniforms = Object.fromEntries(names.map(name => [name, gl.getUniformLocation(program, name)]));
      return { program, vao, texture, uniforms };
    } catch (error) {
      if (vao) gl.deleteVertexArray(vao);
      if (texture) gl.deleteTexture(texture);
      gl.deleteProgram(program);
      throw error;
    } finally {
      for (const shader of shaders) {
        if (gl.isProgram(program)) gl.detachShader(program, shader);
        gl.deleteShader(shader);
      }
    }
  }

  function scaledRadii(style, rect, width, height) {
    const corners = [style.borderTopLeftRadius, style.borderTopRightRadius,
      style.borderBottomRightRadius, style.borderBottomLeftRadius];
    function resolve(value, length) {
      if (!value) return 0;
      if (value.endsWith('%')) return (parseFloat(value) || 0) * length / 100;
      // Computed styles can retain calc() when the value includes a percentage.
      if (value.startsWith('calc(')) {
        const parts = value.match(/[+-]?\s*\d*\.?\d+(?:%|px)/g) || [];
        return Math.max(0, parts.reduce((sum, part) => sum + resolve(part.replace(/\s/g, ''), length), 0));
      }
      return parseFloat(value) || 0;
    }
    const pairs = corners.map(corner => {
      const tokens = corner.match(/calc\([^)]*\)|[^\s]+/g) || [];
      return [resolve(tokens[0], width), resolve(tokens[1] || tokens[0], height)];
    });
    const horizontal = pairs.map(pair => pair[0]);
    const vertical = pairs.map(pair => pair[1]);
    const factor = Math.min(1,
      width / (horizontal[0] + horizontal[1] || 1),
      width / (horizontal[2] + horizontal[3] || 1),
      height / (vertical[0] + vertical[3] || 1),
      height / (vertical[1] + vertical[2] || 1));
    return [
      horizontal.map(value => value * factor * rect.width / width),
      vertical.map(value => value * factor * rect.height / height)
    ];
  }

  global.createLiquidGlass = function createLiquidGlass(area, initial = {}) {
    if (!area || area.nodeType !== 1) throw new TypeError('A glass area element is required.');
    const doc = area.ownerDocument;
    const win = doc.defaultView;
    const marker = 'data-liquid-glass-' + (++instances);
    const targetMarker = marker + '-shape';
    const scope = '[' + marker + ']';
    const shape = scope + ' [' + targetMarker + ']';
    const options = { ...defaults, ...initial };
    const media = win.matchMedia('(prefers-reduced-motion: reduce)');
    const style = doc.createElement('style');
    style.textContent = scope + '{position:relative;isolation:isolate}' +
      shape + '{background:rgba(255,255,255,.08)!important;backdrop-filter:blur(18px) saturate(1.6);' +
      '-webkit-backdrop-filter:blur(18px) saturate(1.6);box-shadow:inset 0 0 0 1px rgba(255,255,255,.17)}' +
      scope + '[data-liquid-glass-rendering] [' + targetMarker + ']{background:transparent!important;' +
      'backdrop-filter:none;-webkit-backdrop-filter:none;box-shadow:none}';
    doc.head.append(style);
    area.setAttribute(marker, '');
    const canvas = doc.createElement('canvas');
    canvas.setAttribute('aria-hidden', 'true');
    Object.assign(canvas.style, {
      position: 'absolute', inset: '0', width: '100%', height: '100%', zIndex: '-1',
      pointerEvents: 'none', visibility: 'hidden'
    });
    area.prepend(canvas);

    const gl = canvas.getContext('webgl2', { alpha: false, antialias: false, powerPreference: 'low-power' });
    const boxes = new Float32Array(limit * 4);
    const radiusX = new Float32Array(limit * 4);
    const radiusY = new Float32Array(limit * 4);
    let shapes = [];
    let pipeline = null;
    let image = null;
    let uploadedImage = null;
    let pointer = null;
    let pendingImage = 0;
    let frame = 0;
    let disposed = false;
    let inside = !win.IntersectionObserver;
    let elapsed = 0;
    let lastFrame = null;
    let dirty = true;
    let lastGeometry = '';
    const listeners = [];
    const resize = win.ResizeObserver ? new win.ResizeObserver(invalidate) : null;
    const intersection = win.IntersectionObserver ? new win.IntersectionObserver(entries => {
      inside = entries[0].isIntersecting;
      if (inside) invalidate();
      else pause();
    }) : null;
    const mutation = new win.MutationObserver(records => {
      if (records.some(record => record.target !== canvas && ![
        targetMarker, marker, 'data-liquid-glass-rendering'
      ].includes(record.attributeName))) refresh();
    });

    function listen(target, event, callback, settings) {
      target.addEventListener(event, callback, settings);
      listeners.push(() => target.removeEventListener(event, callback, settings));
    }

    function setRendering(rendering) {
      area.toggleAttribute('data-liquid-glass-rendering', rendering);
      canvas.style.visibility = rendering ? 'visible' : 'hidden';
    }

    function initialize() {
      if (!gl) return;
      try {
        pipeline = makePipeline(gl);
        uploadedImage = null;
        lastGeometry = '';
        invalidate();
      } catch (error) {
        setRendering(false);
        if (typeof options.onError === 'function') options.onError(error);
      }
    }

    function loadImage(source) {
      const token = ++pendingImage;
      image = null;
      if (source) {
        const candidate = new win.Image();
        candidate.crossOrigin = 'anonymous';
        candidate.onload = () => {
          if (!disposed && token === pendingImage) {
            image = candidate;
            invalidate();
          }
        };
        candidate.onerror = () => {
          if (!disposed && token === pendingImage && typeof options.onError === 'function') {
            options.onError(new Error('Could not load the glass background image.'));
          }
        };
        candidate.src = source;
      }
      invalidate();
    }

    function refresh() {
      if (disposed) return;
      const current = Array.from(area.querySelectorAll('[data-glass]'))
        .filter(element => element.getClientRects().length > 0).slice(0, limit);
      for (const old of shapes) {
        if (!current.includes(old)) {
          old.removeAttribute(targetMarker);
          if (resize) resize.unobserve(old);
        }
      }
      for (const element of current) {
        if (!shapes.includes(element)) {
          element.setAttribute(targetMarker, '');
          if (resize) resize.observe(element);
        }
      }
      shapes = current;
      invalidate();
    }

    function pause() {
      if (frame) win.cancelAnimationFrame(frame);
      frame = 0;
      lastFrame = null;
    }

    function schedule() {
      if (!frame && pipeline && !disposed && inside && !doc.hidden) {
        frame = win.requestAnimationFrame(draw);
      }
    }

    function invalidate() {
      dirty = true;
      schedule();
    }

    function draw(now) {
      frame = 0;
      if (!pipeline || disposed || !inside || doc.hidden) return;
      const areaRect = canvas.getBoundingClientRect();
      if (!areaRect.width || !areaRect.height) return;

      const animatedBackground = !options.image && !media.matches;
      if (animatedBackground && lastFrame !== null) elapsed += Math.min(now - lastFrame, 100) / 1000;
      lastFrame = now;

      const factor = Math.min(win.devicePixelRatio || 1, 1.5);
      const width = Math.max(1, Math.round(areaRect.width * factor));
      const height = Math.max(1, Math.round(areaRect.height * factor));
      const light = pointer ? [pointer.x - areaRect.left, pointer.y - areaRect.top] :
        [areaRect.width * .25, -areaRect.height * .22];
      let count = 0;
      for (const element of shapes) {
        const rect = element.getBoundingClientRect();
        const css = win.getComputedStyle(element);
        if (!rect.width || !rect.height || css.visibility === 'hidden') continue;
        const [x, y] = scaledRadii(css, rect, element.offsetWidth || rect.width, element.offsetHeight || rect.height);
        const index = count++ * 4;
        boxes.set([rect.left - areaRect.left + rect.width * .5, rect.top - areaRect.top + rect.height * .5,
          rect.width, rect.height], index);
        radiusX.set(x, index);
        radiusY.set(y, index);
      }
      const values = count * 4;
      const geometry = [width, height, factor, areaRect.width, areaRect.height, ...light, count,
        ...boxes.subarray(0, values), ...radiusX.subarray(0, values), ...radiusY.subarray(0, values)].join(',');
      if (dirty || animatedBackground || geometry !== lastGeometry) {
        if (canvas.width !== width) canvas.width = width;
        if (canvas.height !== height) canvas.height = height;
        gl.viewport(0, 0, width, height);
        const u = pipeline.uniforms;
        if (image && image !== uploadedImage) {
          gl.bindTexture(gl.TEXTURE_2D, pipeline.texture);
          gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, image);
          uploadedImage = image;
        }
        gl.uniform1i(u.photo, 0);
        gl.uniform1i(u.useImage, image ? 1 : 0);
        gl.uniform2f(u.photoSize, image ? image.naturalWidth : 1, image ? image.naturalHeight : 1);
        gl.uniform2f(u.size, width / factor, height / factor);
        gl.uniform2f(u.pointer, ...light);
        gl.uniform1f(u.dpr, factor);
        gl.uniform1f(u.time, animatedBackground ? elapsed : 0);
        gl.uniform1f(u.rim, numeric('rimWidth', .1));
        gl.uniform1f(u.bend, numeric('bend', 0));
        gl.uniform1f(u.dispersion, numeric('dispersion', 0));
        gl.uniform1f(u.zoom, numeric('zoom', .01));
        gl.uniform1f(u.shine, numeric('highlight', 0));
        gl.uniform1i(u.count, count);
        gl.uniform4fv(u['boxes[0]'], boxes);
        gl.uniform4fv(u['radiusX[0]'], radiusX);
        gl.uniform4fv(u['radiusY[0]'], radiusY);
        gl.drawArrays(gl.TRIANGLES, 0, 3);
        dirty = false;
        lastGeometry = geometry;
        setRendering(true);
      }

      const animating = area.getAnimations && area.getAnimations({ subtree: true })
        .some(animation => animation.playState === 'running' || animation.pending);
      if (animatedBackground || animating) schedule();
      else lastFrame = null;
    }

    function numeric(name, minimum) {
      return Math.max(minimum, Number.isFinite(options[name]) ? options[name] : defaults[name]);
    }

    if (resize) resize.observe(area);
    if (intersection) intersection.observe(area);
    mutation.observe(area, { subtree: true, childList: true, attributes: true });
    listen(area, 'pointermove', event => {
      pointer = { x: event.clientX, y: event.clientY };
      schedule();
    }, { passive: true });
    listen(area, 'pointerleave', () => { pointer = null; schedule(); }, { passive: true });
    listen(win, 'resize', refresh, { passive: true });
    listen(win, 'scroll', schedule, { capture: true, passive: true });
    listen(doc, 'visibilitychange', () => doc.hidden ? pause() : refresh());
    listen(media, 'change', invalidate);
    for (const event of ['transitionrun', 'transitionend', 'transitioncancel', 'animationstart', 'animationend', 'animationcancel']) {
      listen(area, event, schedule, true);
    }
    listen(canvas, 'webglcontextlost', event => {
      event.preventDefault();
      pipeline = null;
      pause();
      setRendering(false);
    });
    listen(canvas, 'webglcontextrestored', initialize);
    refresh();
    initialize();
    if (gl && options.image) loadImage(options.image);

    return {
      set(next = {}) {
        if (disposed) return;
        const previous = options.image;
        Object.assign(options, next);
        if (gl && options.image !== previous) loadImage(options.image);
        invalidate();
      },
      refresh,
      destroy() {
        if (disposed) return;
        disposed = true;
        pendingImage++;
        pause();
        if (intersection) intersection.disconnect();
        if (resize) resize.disconnect();
        mutation.disconnect();
        listeners.forEach(remove => remove());
        for (const element of shapes) element.removeAttribute(targetMarker);
        if (pipeline) {
          gl.deleteTexture(pipeline.texture);
          gl.deleteVertexArray(pipeline.vao);
          gl.deleteProgram(pipeline.program);
        }
        setRendering(false);
        area.removeAttribute(marker);
        canvas.remove();
        style.remove();
      }
    };
  };
})(window);
