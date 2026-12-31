(() => {
  "use strict";

  /* ---------- GitHub data: stars / latest release ---------- */

  const REPO = "LeoonLiang/BlueMate";
  const API = `https://api.github.com/repos/${REPO}`;
  const ASSETS = { arm: "BlueMate-Apple-Silicon.zip", intel: "BlueMate-Intel.zip" };

  async function getJSON(url) {
    const res = await fetch(url, { headers: { Accept: "application/vnd.github+json" } });
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    return res.json();
  }

  function formatCount(n) {
    return n >= 1000 ? `${(n / 1000).toFixed(1).replace(/\.0$/, "")}k` : String(n);
  }

  getJSON(API).then((repo) => {
    if (typeof repo.stargazers_count !== "number") return;
    document.querySelectorAll("[data-star-count]").forEach((el) => {
      el.textContent = formatCount(repo.stargazers_count);
    });
  }).catch(() => {});

  getJSON(`${API}/releases/latest`).then((release) => {
    if (!release || !release.tag_name) return;
    const published = release.published_at ? new Date(release.published_at) : null;
    const date = published && !Number.isNaN(published.getTime())
      ? `${published.getFullYear()}-${String(published.getMonth() + 1).padStart(2, "0")}-${String(published.getDate()).padStart(2, "0")}`
      : "";
    const label = `最新版 ${release.tag_name}${date ? ` · ${date}` : ""}`;
    document.querySelectorAll("[data-version]").forEach((el) => { el.textContent = label; });
    for (const [arch, name] of Object.entries(ASSETS)) {
      const asset = (release.assets || []).find((a) => a.name === name);
      if (!asset || !asset.browser_download_url) continue;
      document.querySelectorAll(`[data-dl="${arch}"]`).forEach((a) => { a.href = asset.browser_download_url; });
    }
  }).catch(() => {});

  /* ---------- architecture recommendation ---------- */

  async function detectArch() {
    let arch = null;
    try {
      if (navigator.userAgentData && navigator.userAgentData.getHighEntropyValues) {
        const data = await navigator.userAgentData.getHighEntropyValues(["architecture", "platform"]);
        if (data.platform === "macOS") arch = data.architecture === "x86" ? "intel" : "arm";
      }
    } catch (e) { /* ignore */ }
    if (!arch) {
      const isMac = /Macintosh|Mac OS X/.test(navigator.userAgent || "") || /Mac/.test(navigator.platform || "");
      // Safari 无法区分 Apple Silicon 与 Intel，按更常见的 Apple 芯片推荐
      if (isMac) arch = "arm";
    }
    if (!arch) return;
    document.querySelectorAll("[data-rec]").forEach((el) => { el.hidden = el.dataset.rec !== arch; });
    document.querySelectorAll(".cta [data-dl]").forEach((btn) => {
      btn.classList.toggle("primary", btn.dataset.dl === arch);
    });
  }
  detectArch();

  /* ---------- connection popup demo ---------- */

  const demo = document.getElementById("demo");
  if (!demo) return;

  const COLS = 8;
  const CELL = 360;
  const FRAMES = 61;
  const FRAME_START = 90;      // ms: beginTime +0.09 in ProductSequence
  const FRAME_DURATION = 1140; // ms: CAKeyframeAnimation duration 1.14
  const HOLD = 4000;           // ms: popup stays 4 seconds
  const LEAVE = 200;           // ms: fade out
  const GAP = 1100;            // ms: pause before looping

  const PRODUCTS = {
    "airpods-pro": { title: "AirPods Pro", battery: [["左", 82], ["右", 79], ["盒", 65]] },
    "airpods-mid": { title: "AirPods", battery: [["左", 82], ["右", 79], ["盒", 65]] },
    "airpods-max-midnight": { title: "AirPods Max", battery: [["", 82]] },
    "clip": { title: "HUAWEI FreeClip", battery: [["", 82]] }
  };
  const PRODUCT_ORDER = ["airpods-pro", "airpods-mid", "airpods-max-midnight", "clip"];

  const ICON_CLOSE = '<svg viewBox="0 0 10 10" aria-hidden="true"><path d="M1.5 1.5l7 7M8.5 1.5l-7 7" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/></svg>';
  const ICON_CHECK = '<svg viewBox="0 0 16 16" aria-hidden="true"><circle cx="8" cy="8" r="7" fill="#34c759"/><path d="M4.8 8.2l2.1 2.1 4.3-4.4" fill="none" stroke="#fff" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/></svg>';

  function batteryIcon(percent) {
    const fill = Math.max(2, (16.6 * percent) / 100);
    return `<svg viewBox="0 0 26 13" aria-hidden="true"><rect x="1" y="1" width="21" height="11" rx="3" fill="none" stroke="#34c759" stroke-opacity=".45" stroke-width="1.4"/><rect x="2.7" y="2.7" width="${fill.toFixed(2)}" height="7.6" rx="1.7" fill="#34c759"/><path d="M23.6 4.7v3.6" stroke="#34c759" stroke-opacity=".55" stroke-width="1.7" stroke-linecap="round"/></svg>`;
  }

  function batteryHTML(items) {
    return items.map(([label, pct]) => (
      `<span class="batt">${label ? `<span class="lvl">${label}</span>` : ""}<span class="pct">${pct}%</span>${batteryIcon(pct)}</span>`
    )).join("");
  }

  const stage = document.getElementById("stage");
  const stageFrame = document.getElementById("stage-frame");
  const productsSeg = document.getElementById("demo-products");
  const stylesSeg = document.getElementById("demo-styles");
  const themesSeg = document.getElementById("demo-themes");
  const replayBtn = document.getElementById("demo-replay");
  const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)");

  const state = { product: "airpods-pro", style: "card", theme: "light" };
  const params = new URLSearchParams(window.location.search);
  if (PRODUCT_ORDER.includes(params.get("product"))) state.product = params.get("product");
  if (["card", "compact"].includes(params.get("style"))) state.style = params.get("style");
  if (["light", "dark"].includes(params.get("theme"))) state.theme = params.get("theme");
  for (const [seg, key] of [[stylesSeg, "style"], [themesSeg, "theme"]]) {
    seg.querySelectorAll("button[data-value]").forEach((b) => {
      b.setAttribute("aria-pressed", String(b.dataset.value === state[key]));
    });
  }
  const sprites = new Map();
  let popup = null;
  let canvas = null;
  let ctx = null;
  let sprite = null;
  let raf = 0;
  let cycleStart = 0;
  let leaving = false;
  let inView = true;
  let currentFrame = -1;
  let applyToken = 0;
  const loaded = new Set();
  let prefetched = false;

  const loadingEl = document.createElement("div");
  loadingEl.className = "stage-loading";
  loadingEl.setAttribute("role", "status");
  loadingEl.setAttribute("aria-live", "polite");
  loadingEl.innerHTML = '<span class="loader" aria-hidden="true"></span><span class="loading-text"></span>';
  const loadingText = loadingEl.querySelector(".loading-text");
  let loadingShown = false;

  function showLoading(text) {
    loadingText.textContent = text;
    if (!loadingShown) {
      stopLoop();
      stageFrame.replaceChildren(loadingEl);
      loadingShown = true;
    }
    popup = null;
    canvas = null;
    ctx = null;
    sprite = null;
  }

  function hideLoading() {
    if (!loadingShown) return;
    loadingEl.remove();
    loadingShown = false;
  }

  PRODUCT_ORDER.forEach((id) => {
    const b = document.createElement("button");
    b.type = "button";
    b.dataset.value = id;
    b.textContent = PRODUCTS[id].title.replace(/^HUAWEI /, "");
    b.setAttribute("aria-pressed", String(id === state.product));
    productsSeg.appendChild(b);
  });

  function loadSprite(id) {
    if (!sprites.has(id)) {
      sprites.set(id, new Promise((resolve, reject) => {
        const img = new Image();
        img.decoding = "async";
        img.onload = () => resolve(img);
        img.onerror = () => reject(new Error(`无法加载 ${id} 动画帧`));
        img.src = `assets/frames/${id}.webp`;
      }));
    }
    return sprites.get(id);
  }

  function buildPopup() {
    const product = PRODUCTS[state.product];
    const el = document.createElement("div");
    el.className = `popup popup-${state.style}`;
    el.setAttribute("role", "img");
    el.setAttribute("aria-label", `连接弹窗预览：${product.title} 已连接`);
    if (state.style === "card") {
      el.innerHTML = `
        <span class="popup-close" aria-hidden="true">${ICON_CLOSE}</span>
        <div class="popup-title">${product.title}</div>
        <div class="popup-status">${ICON_CHECK}<span>已连接</span></div>
        <canvas class="popup-art" width="360" height="360"></canvas>
        <div class="popup-batteries">${batteryHTML(product.battery)}</div>`;
    } else {
      el.innerHTML = `
        <canvas class="popup-art" width="104" height="104"></canvas>
        <div class="compact-text">
          <div class="popup-title">${product.title}</div>
          <div class="popup-batteries">${batteryHTML(product.battery)}</div>
        </div>
        <span class="popup-close" aria-hidden="true">${ICON_CLOSE}</span>`;
    }
    return el;
  }

  function drawFrame(index) {
    if (!ctx || !sprite || index === currentFrame) return;
    currentFrame = index;
    const col = index % COLS;
    const row = Math.floor(index / COLS);
    ctx.clearRect(0, 0, canvas.width, canvas.height);
    ctx.drawImage(sprite, col * CELL, row * CELL, CELL, CELL, 0, 0, canvas.width, canvas.height);
  }

  function stopLoop() {
    cancelAnimationFrame(raf);
    raf = 0;
  }

  function playFrameAt(t) {
    let index = t < FRAME_START ? 0 : Math.floor(((t - FRAME_START) / FRAME_DURATION) * FRAMES);
    index = Math.max(0, Math.min(FRAMES - 1, index));
    drawFrame(index);
  }

  function restart() {
    stopLoop();
    if (!popup) return;
    popup.classList.remove("is-entering", "is-leaving");
    void popup.offsetWidth;
    leaving = false;
    currentFrame = -1;

    if (reduceMotion.matches) {
      drawFrame(FRAMES - 1);
      return;
    }
    popup.classList.add("is-entering");
    cycleStart = performance.now();
    playFrameAt(0);
    if (inView) raf = requestAnimationFrame(tick);
  }

  function tick(now) {
    if (!popup) return;
    const t = now - cycleStart;

    if (!leaving && t >= FRAME_START) playFrameAt(t);

    if (!leaving && t >= HOLD) {
      leaving = true;
      popup.classList.remove("is-entering");
      void popup.offsetWidth;
      popup.classList.add("is-leaving");
    }
    if (leaving && t >= HOLD + LEAVE + GAP) {
      leaving = false;
      popup.classList.remove("is-leaving");
      void popup.offsetWidth;
      popup.classList.add("is-entering");
      cycleStart = now;
      currentFrame = -1;
      playFrameAt(0);
    }
    raf = requestAnimationFrame(tick);
  }

  async function applyState() {
    stage.dataset.style = state.style;
    stage.dataset.theme = state.theme;
    const token = ++applyToken;
    const product = PRODUCTS[state.product];

    let img = null;
    if (loaded.has(state.product)) {
      try { img = await loadSprite(state.product); } catch (e) { img = null; }
    }
    if (!img) {
      // 切换产品期间先停掉旧动画并显示加载状态，避免旧序列继续播放
      showLoading(`正在加载 ${product.title} 动画…`);
      try {
        img = await loadSprite(state.product);
      } catch (e) {
        if (token === applyToken) {
          sprites.delete(state.product);
          loadingEl.classList.add("is-error");
          loadingText.textContent = "动画加载失败，点「重播」重试";
        }
        return;
      }
    }
    if (token !== applyToken) return;

    loadingEl.classList.remove("is-error");
    hideLoading();
    const next = buildPopup();
    stageFrame.replaceChildren(next);
    popup = next;
    canvas = popup.querySelector("canvas");
    ctx = canvas.getContext("2d");
    sprite = img;
    loaded.add(state.product);
    currentFrame = -1;
    restart();
    prefetchOthers();
  }

  function prefetchOthers() {
    if (prefetched) return;
    prefetched = true;
    const run = () => {
      PRODUCT_ORDER.forEach((id) => {
        if (id === state.product || sprites.has(id)) return;
        loadSprite(id).then(() => loaded.add(id)).catch(() => { sprites.delete(id); });
      });
    };
    if ("requestIdleCallback" in window) window.requestIdleCallback(run, { timeout: 2500 });
    else setTimeout(run, 900);
  }

  function bindSeg(seg, key) {
    seg.addEventListener("click", (ev) => {
      const btn = ev.target.closest("button[data-value]");
      if (!btn || btn.dataset.value === state[key]) return;
      state[key] = btn.dataset.value;
      seg.querySelectorAll("button").forEach((b) => b.setAttribute("aria-pressed", String(b === btn)));
      applyState();
    });
  }
  bindSeg(productsSeg, "product");
  bindSeg(stylesSeg, "style");
  bindSeg(themesSeg, "theme");

  replayBtn.addEventListener("click", () => {
    if (sprite && popup) restart();
    else applyState();
  });

  if ("IntersectionObserver" in window) {
    const io = new IntersectionObserver((entries) => {
      const visible = entries[0].isIntersecting;
      if (visible === inView) return;
      inView = visible;
      if (!visible) {
        stopLoop();
      } else if (popup && !reduceMotion.matches) {
        restart();
      }
    }, { threshold: 0.15 });
    io.observe(stage);
  }

  if (reduceMotion.addEventListener) {
    reduceMotion.addEventListener("change", () => { if (sprite) restart(); });
  }

  applyState();
})();
