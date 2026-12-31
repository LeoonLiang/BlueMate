(() => {
  "use strict";

  /* ---------- language ---------- */

  const LANG_KEY = "bluemate-lang";
  const FALLBACK_VERSION = "v1.2.1";

  const I18N = {
    zh: {
      "meta.title": "BlueMate · 菜单栏里的蓝牙管家",
      "meta.description": "BlueMate 蓝牙管家：原生 macOS 菜单栏蓝牙管理工具。一键连接与断开设备，连接时弹出 61 帧开盖动画与电量卡片，还能重启蓝牙、接管系统蓝牙图标。免费开源，支持 Intel 与 Apple 芯片。",
      "meta.ogDescription": "原生 macOS 菜单栏蓝牙管理工具：一键连接断开、连接弹窗开盖动画、重启蓝牙、接管系统蓝牙图标。",
      "meta.latest": "最新版 {version}",

      "nav.home": "BlueMate 首页",
      "nav.label": "页面导航",
      "nav.features": "功能",
      "nav.artworks": "支持设备",
      "nav.shots": "截图",
      "nav.download": "下载",
      "nav.contribute": "贡献动画",
      "nav.lang": "切换语言",
      "nav.star": "在 GitHub 上 Star BlueMate",

      "hero.eyebrow": "macOS 菜单栏蓝牙管理工具",
      "hero.title": "菜单栏里的<br>蓝牙管家。",
      "hero.lede": "一键连接与断开、电量一目了然。设备连上的一刻，弹出一张开盖动画卡片——这是给 AirPods 的仪式感，也是专治「连上耳机没声音」的小工具。",
      "hero.dlArm": "下载 Apple 芯片版",
      "hero.dlArmSub": "Apple Silicon · M 系列",
      "hero.dlIntel": "下载 Intel 版",
      "hero.dlIntelSub": "x86_64 · 旧款 Mac",
      "hero.recommended": "推荐",
      "hero.metaOs": "macOS 13 及以上",

      "demo.productsAria": "选择产品",
      "demo.stylesAria": "弹窗样式",
      "demo.styleCard": "卡片",
      "demo.styleCompact": "胶囊",
      "demo.themesAria": "深浅外观",
      "demo.themeLight": "浅色",
      "demo.themeDark": "深色",
      "demo.replay": "重播",
      "demo.hint": "与应用内同一套 61 帧序列 · 1.14 秒开盖 · 停留 4 秒",
      "demo.popupStatus": "已连接",
      "demo.popupAria": "连接弹窗预览：{product} 已连接",
      "demo.loading": "正在加载 {product} 动画…",
      "demo.loadError": "动画加载失败，点「重播」重试",
      "battery.left": "左",
      "battery.right": "右",
      "battery.case": "盒",

      "features.eyebrow": "01 — 功能",
      "features.title": "小工具，管好每一条蓝牙连接。",
      "feature1.title": "设备列表",
      "feature1.body": "已连接与未连接分组显示，一键连接或断开。音频设备按系统信息标注「音乐和通话」「音乐播放」「语音通话」，缺少 A2DP 时提醒重新连接。",
      "feature2.title": "连接弹窗",
      "feature2.body": "设备连上的一刻，61 帧开盖动画卡片弹出 4 秒，电量以系统读数为准，多台设备依次排队。同一设备 5 分钟内重连不重复弹出（可切换「总是提醒」，点问号看规则），手动点「连接」始终弹出；也可切换为右上角胶囊或关闭。",
      "feature3.title": "重启蓝牙",
      "feature3.body": "一键结束卡死的 bluetoothd，等待系统拉起后自动回连之前的设备——专治「连上耳机没声音」。",
      "feature4.title": "蓝牙开关",
      "feature4.body": "菜单栏直接开关蓝牙，关闭前有确认提示；断开键盘、鼠标等输入设备前同样会二次确认，避免误触。",
      "feature5.title": "接管图标位",
      "feature5.body": "自绘蓝牙符文与系统图标同形同尺寸，接管原来的菜单栏槽位，还可一键隐藏或恢复系统蓝牙图标。",
      "feature6.title": "更新与素材库",
      "feature6.body": "软件更新与素材库拆成两个弹窗：一个查看更新内容并更新应用，一个按需下载、更新或删除耳机素材；素材托管在远端清单，新增素材无需等待发版。",

      "artworks.eyebrow": "02 — 支持设备",
      "artworks.title": "支持的耳机，连上就有动画。",
      "artworks.lede": "设备名称命中关键词即自动匹配配图；其余素材在「素材库」按需下载。识别不准时，在设备列表右键设备 →「连接弹窗配图」手动指定机型，选「自动识别」恢复。",
      "artworks.animated": "61 帧动画",
      "artworks.static": "静态配图",
      "artworks.bundled": "内置",
      "artworks.overrideAlt": "BlueMate 设备列表浅色外观：右键「必须再活五十年」耳机，展开「连接弹窗配图」子菜单，列出自动识别与已下载的耳机动画素材",
      "artworks.overrideCaption": "识别不准？右键设备 →「连接弹窗配图」→ 选择机型",
      "artworks.step1": "在设备列表右键识别不准的设备",
      "artworks.step2": "移到「连接弹窗配图」，展开已下载素材",
      "artworks.step3": "选择对应机型；选「自动识别」恢复按名称匹配",

      "shots.eyebrow": "03 — 截图",
      "shots.title": "浅色与深色，都长在系统里。",
      "shots.lede": "macOS 26 使用 Liquid Glass，旧系统回退原生材质。外观默认跟随系统，也可以在设置里固定为浅色或深色。",
      "shots.devicesLightAlt": "BlueMate 设备列表浅色外观：已连接 AirPods Pro 与 Magic Keyboard，下方为未连接设备",
      "shots.devicesLightCaption": "设备列表 · 浅色",
      "shots.devicesDarkAlt": "BlueMate 设备列表深色外观",
      "shots.devicesDarkCaption": "设备列表 · 深色",
      "shots.settingsLightAlt": "BlueMate 设置页浅色外观：语言、外观、连接弹窗、重复连接提醒、登录项与故障排查",
      "shots.settingsLightCaption": "设置 · 浅色",
      "shots.settingsDarkAlt": "BlueMate 设置页深色外观",
      "shots.settingsDarkCaption": "设置 · 深色",

      "download.eyebrow": "04 — 下载",
      "download.title": "选择你的芯片，下载即用。",
      "download.lede": "macOS 13 及以上 · 两个安装包均为原生架构，完全免费开源。",
      "dl.armNote": "适用于 M1 / M2 / M3 / M4 系列 Mac",
      "dl.intelNote": "适用于 x86_64 架构的旧款 Mac",
      "install.title": "安装说明",
      "install.step1": "打开下载好的 DMG，把 <code>BlueMate.app</code> 拖入「应用程序」文件夹。",
      "install.step2": "首次打开若提示「无法验证开发者」：点「完成」，打开 <code>系统设置 → 隐私与安全性</code>，在底部「安全性」处点「仍要打开」，输入密码后再点「仍要打开」。macOS 13/14 也可以右键点按 BlueMate 选择「打开」。",
      "install.step3": "无需安装额外工具：应用已内置 blueutil，安装后即可连接、断开与开关蓝牙。",
      "install.step4": "在设置里打开「登录时自动启动」。之后的版本在「软件更新」弹窗一键更新，无需重新下载 DMG；耳机素材在「素材库」弹窗按需下载。",
      "install.note": "应用为 ad-hoc 签名，每次更新后首次操作蓝牙时，系统可能再次询问权限，点「允许」即可；也可以在终端执行 <code>xattr -dr com.apple.quarantine /Applications/BlueMate.app</code> 跳过首次打开拦截。也可以前往 <a href=\"https://github.com/LeoonLiang/BlueMate/releases\">GitHub Releases</a> 手动下载任意版本。",

      "contribute.eyebrow": "05 — 一起玩",
      "contribute.title": "欢迎 PR 更多产品动画。",
      "contribute.lede": "素材托管在远端清单 site/artworks（AirPods、AirPods Pro、AirPods Max 默认内置，其余按需下载）。有新耳机的素材？欢迎提交 PR，合并后无需发版即可生效。",
      "contribute.step1Title": "准备序列或静态图",
      "contribute.step1Body": "61 帧序列排成 8 列、2880×2880 的透明背景 WebP 雪碧图（360×360 一格），或单张静态 PNG，放入 <code>site/artworks/</code>。",
      "contribute.step2Title": "登记型号",
      "contribute.step2Body": "在 <code>site/artworks/manifest.json</code> 添加条目，填写 <code>id</code>、<code>title</code>、设备名称关键词 <code>keywords</code> 与文件信息；需要随应用内置的素材加 <code>bundled: true</code>。",
      "contribute.step3Title": "同步清单并提交 PR",
      "contribute.step3Body": "运行 <code>python3 scripts/update-artwork-manifests.py</code> 自动回填 SHA-256 与大小并同步内置素材；<code>swift test</code> 会校验清单、摘要与全部序列可解码。",
      "contribute.pr": "发起 Pull Request",
      "contribute.issue": "在 Issue 提供素材",

      "star.eyebrow": "06 — 如果它好用",
      "star.title": "在 GitHub 点个 Star。",
      "star.lede": "点一下 Star，让更多用 Mac 的人看见这个小工具。",

      "footer.linksAria": "页脚链接",
      "footer.changelog": "更新日志",
      "footer.disclaimer": "Apple AirPods、HUAWEI、Samsung、vivo、HONOR、Xiaomi、OPPO、Beats 等产品图与模型渲染序列的权利归原权利人，仅用于产品功能展示，不随 MIT 协议授权。应用通过 GitHub Releases 分发与更新。"
    },
    en: {
      "meta.title": "BlueMate · Bluetooth Manager in the Menu Bar",
      "meta.description": "BlueMate is a native macOS menu bar Bluetooth manager. Connect or disconnect devices in one click, see a 61-frame lid-opening animation and battery card on connect, restart Bluetooth, and take over the system Bluetooth icon. Free and open source, for Intel and Apple Silicon.",
      "meta.ogDescription": "Native macOS menu bar Bluetooth manager: one-click connect and disconnect, lid-opening connection popup, restart Bluetooth, and take over the system Bluetooth icon.",
      "meta.latest": "Latest {version}",

      "nav.home": "BlueMate home",
      "nav.label": "Page navigation",
      "nav.features": "Features",
      "nav.artworks": "Devices",
      "nav.shots": "Screenshots",
      "nav.download": "Download",
      "nav.contribute": "Contribute Animations",
      "nav.lang": "Switch language",
      "nav.star": "Star BlueMate on GitHub",

      "hero.eyebrow": "Bluetooth manager for the macOS menu bar",
      "hero.title": "Your menu bar<br>Bluetooth manager.",
      "hero.lede": "One-click connect and disconnect, with battery levels at a glance. The moment a device connects, a lid-opening animation card pops up — a little ritual for AirPods, and a neat fix for “connected but no sound”.",
      "hero.dlArm": "Download for Apple Silicon",
      "hero.dlArmSub": "Apple Silicon · M series",
      "hero.dlIntel": "Download for Intel",
      "hero.dlIntelSub": "x86_64 · Older Macs",
      "hero.recommended": "Recommended",
      "hero.metaOs": "macOS 13 or later",

      "demo.productsAria": "Choose product",
      "demo.stylesAria": "Popup style",
      "demo.styleCard": "Card",
      "demo.styleCompact": "Capsule",
      "demo.themesAria": "Appearance",
      "demo.themeLight": "Light",
      "demo.themeDark": "Dark",
      "demo.replay": "Replay",
      "demo.hint": "Same 61-frame sequence as the app · 1.14s lid opening · 4s on screen",
      "demo.popupStatus": "Connected",
      "demo.popupAria": "Connection popup preview: {product} connected",
      "demo.loading": "Loading {product} animation…",
      "demo.loadError": "Failed to load animation. Click Replay to retry.",
      "battery.left": "L",
      "battery.right": "R",
      "battery.case": "C",

      "features.eyebrow": "01 — Features",
      "features.title": "A tiny utility for every Bluetooth connection.",
      "feature1.title": "Device List",
      "feature1.body": "Connected and disconnected devices are grouped with one-click connect or disconnect. Audio devices show “Music & Calls”, “Music Playback”, or “Voice Calls” based on system info, and warn you to reconnect when A2DP is missing.",
      "feature2.title": "Connection Popup",
      "feature2.body": "When a device connects, a 61-frame lid-opening card appears for 4 seconds with battery levels from the system, queuing multiple devices one by one. The same device reconnecting within 5 minutes stays quiet (switchable to Always Remind; click the question mark for rules); clicking Connect manually always shows it. The top-right capsule or Off remain available in Settings.",
      "feature3.title": "Restart Bluetooth",
      "feature3.body": "Ends a stuck bluetoothd in one click, waits for the system to relaunch it, then reconnects previous devices — a neat fix for “connected but no sound”.",
      "feature4.title": "Bluetooth Toggle",
      "feature4.body": "Toggle Bluetooth right from the menu bar, with a confirmation prompt before turning it off. Disconnecting keyboards, mice, and other input devices also asks first to prevent accidents.",
      "feature5.title": "Take Over the Icon Slot",
      "feature5.body": "A custom-drawn Bluetooth rune matches the system icon’s shape and size and takes over its original menu bar slot. You can also hide or restore the system Bluetooth icon in one click.",
      "feature6.title": "Updates & Artwork Library",
      "feature6.body": "Software Update and Artwork Library are two separate dialogs: one shows release notes and installs new versions, the other downloads, updates, or removes headphone artwork on demand. Artwork lives in a remote manifest, so new artwork never waits for an app release.",

      "artworks.eyebrow": "02 — Supported Devices",
      "artworks.title": "Supported earbuds, animated on connect.",
      "artworks.lede": "Device names are matched automatically by keyword; other artwork downloads on demand from Artwork Library. If a device isn’t recognized, right-click it in the device list → Popup Artwork to pick a model, or choose Auto Detect to restore name matching.",
      "artworks.animated": "61-frame animation",
      "artworks.static": "Static artwork",
      "artworks.bundled": "Bundled",
      "artworks.overrideAlt": "BlueMate device list in light appearance: right-clicking the “必须再活五十年” headphones opens the Popup Artwork submenu with Auto Detect and downloaded artwork options",
      "artworks.overrideCaption": "Not recognized? Right-click the device → Popup Artwork → pick a model",
      "artworks.step1": "Right-click the device that isn’t recognized in the device list",
      "artworks.step2": "Hover Popup Artwork to list your downloaded artwork",
      "artworks.step3": "Pick the matching model, or Auto Detect to restore name matching",

      "shots.eyebrow": "03 — Screenshots",
      "shots.title": "Light and dark, both at home in the system.",
      "shots.lede": "macOS 26 uses Liquid Glass; older systems fall back to native materials. Appearance follows the system by default, or can be fixed to light or dark in Settings.",
      "shots.devicesLightAlt": "BlueMate device list in light appearance: connected AirPods Pro and Magic Keyboard, with disconnected devices below",
      "shots.devicesLightCaption": "Device List · Light",
      "shots.devicesDarkAlt": "BlueMate device list in dark appearance",
      "shots.devicesDarkCaption": "Device List · Dark",
      "shots.settingsLightAlt": "BlueMate settings page in light appearance: language, appearance, connection popup, repeat connection alerts, login item, and troubleshooting",
      "shots.settingsLightCaption": "Settings · Light",
      "shots.settingsDarkAlt": "BlueMate settings page in dark appearance",
      "shots.settingsDarkCaption": "Settings · Dark",

      "download.eyebrow": "04 — Download",
      "download.title": "Pick your chip and download.",
      "download.lede": "macOS 13 or later · Both packages are native builds, completely free and open source.",
      "dl.armNote": "For M1 / M2 / M3 / M4 Macs",
      "dl.intelNote": "For older x86_64 Macs",
      "install.title": "Installation",
      "install.step1": "Open the downloaded DMG and drag <code>BlueMate.app</code> into the Applications folder.",
      "install.step2": "If macOS says the developer cannot be verified on first launch: click Done, open <code>System Settings → Privacy &amp; Security</code>, click Open Anyway under Security at the bottom, and authenticate. On macOS 13 and 14 you can also right-click BlueMate and choose Open.",
      "install.step3": "No extra tools needed: blueutil is bundled with the app, so connecting, disconnecting and toggling Bluetooth work right after install.",
      "install.step4": "Turn on “Launch at Login” in Settings. Future versions update in one click from the Software Update window — no need to download the DMG again; headphone artwork is downloaded on demand from Artwork Library.",
      "install.note": "The app is ad-hoc signed, so macOS may ask for Bluetooth permission again after each update — just click Allow. You can also run <code>xattr -dr com.apple.quarantine /Applications/BlueMate.app</code> in Terminal to skip the first-launch block. You can also download any version manually from <a href=\"https://github.com/LeoonLiang/BlueMate/releases\">GitHub Releases</a>.",

      "contribute.eyebrow": "05 — Join In",
      "contribute.title": "PRs for more product animations welcome.",
      "contribute.lede": "Artwork lives in the remote manifest at site/artworks (AirPods, AirPods Pro, and AirPods Max are bundled; the rest download on demand). Got assets for another pair? PRs are welcome — merged artwork goes live without an app release.",
      "contribute.step1Title": "Prepare a sequence or static image",
      "contribute.step1Body": "Pack 61 transparent frames into an 8-column, 2880×2880 WebP spritesheet (360×360 per cell), or use a single static PNG, and place it in <code>site/artworks/</code>.",
      "contribute.step2Title": "Register the model",
      "contribute.step2Body": "Add an entry to <code>site/artworks/manifest.json</code> with id, title, device name keywords, and file info; mark it <code>bundled: true</code> only for artwork shipped inside the app.",
      "contribute.step3Title": "Sync the manifest and open a PR",
      "contribute.step3Body": "Run <code>python3 scripts/update-artwork-manifests.py</code> to fill in SHA-256 and size and sync bundled artwork. <code>swift test</code> verifies the manifests, digests, and that every sequence decodes.",
      "contribute.pr": "Open a Pull Request",
      "contribute.issue": "Share Assets in an Issue",

      "star.eyebrow": "06 — If It Helps",
      "star.title": "Star it on GitHub.",
      "star.lede": "One click helps more Mac users discover this little tool.",

      "footer.linksAria": "Footer links",
      "footer.changelog": "Changelog",
      "footer.disclaimer": "Apple AirPods, HUAWEI, Samsung, vivo, HONOR, Xiaomi, OPPO, Beats, and other product images and rendered sequences remain the property of their respective owners. They are shown only to demonstrate product features and are not covered by the MIT License. The app is distributed and updated via GitHub Releases."
    }
  };

  function detectLang() {
    try {
      const saved = localStorage.getItem(LANG_KEY);
      if (saved === "zh" || saved === "en") return saved;
    } catch (e) { /* ignore */ }
    const languages = navigator.languages && navigator.languages.length
      ? navigator.languages
      : [navigator.language || "en"];
    return String(languages[0]).toLowerCase().startsWith("zh") ? "zh" : "en";
  }

  let currentLang = detectLang();
  let latestRelease = null;
  let onLanguageChange = null;

  function t(key, vars) {
    const table = I18N[currentLang] || I18N.zh;
    let value = table[key] !== undefined ? table[key] : (I18N.zh[key] !== undefined ? I18N.zh[key] : key);
    if (vars) {
      for (const name of Object.keys(vars)) {
        value = value.split(`{${name}}`).join(vars[name]);
      }
    }
    return value;
  }

  function renderVersion() {
    const version = latestRelease
      ? `${latestRelease.tag}${latestRelease.date ? ` · ${latestRelease.date}` : ""}`
      : FALLBACK_VERSION;
    const label = t("meta.latest", { version });
    document.querySelectorAll("[data-version]").forEach((el) => { el.textContent = label; });
  }

  function applyLanguage(lang) {
    currentLang = lang === "zh" ? "zh" : "en";
    document.documentElement.lang = currentLang === "zh" ? "zh-CN" : "en";
    document.querySelectorAll("[data-i18n]").forEach((el) => {
      el.textContent = t(el.dataset.i18n);
    });
    document.querySelectorAll("[data-i18n-html]").forEach((el) => {
      el.innerHTML = t(el.dataset.i18nHtml);
    });
    document.querySelectorAll("[data-i18n-attr]").forEach((el) => {
      el.dataset.i18nAttr.split(",").forEach((pair) => {
        const idx = pair.indexOf(":");
        if (idx < 1) return;
        el.setAttribute(pair.slice(0, idx).trim(), t(pair.slice(idx + 1).trim()));
      });
    });
    document.querySelectorAll("[data-lang]").forEach((btn) => {
      btn.setAttribute("aria-pressed", String(btn.dataset.lang === currentLang));
    });
    renderVersion();
  }

  applyLanguage(currentLang);

  document.querySelectorAll("[data-lang]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const lang = btn.dataset.lang;
      if (lang === currentLang) return;
      try { localStorage.setItem(LANG_KEY, lang); } catch (e) { /* ignore */ }
      applyLanguage(lang);
      if (onLanguageChange) onLanguageChange();
    });
  });

  /* ---------- GitHub data: stars / latest release ---------- */

  const REPO = "LeoonLiang/BlueMate";
  const API = `https://api.github.com/repos/${REPO}`;
  const ASSETS = { arm: "BlueMate-Apple-Silicon.dmg", intel: "BlueMate-Intel.dmg" };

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
    latestRelease = { tag: release.tag_name, date };
    renderVersion();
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
    "airpods-pro": { title: "AirPods Pro", battery: [["left", 82], ["right", 79], ["case", 65]] },
    "airpods-mid": { title: "AirPods", battery: [["left", 82], ["right", 79], ["case", 65]] },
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
      `<span class="batt">${label ? `<span class="lvl">${t(`battery.${label}`)}</span>` : ""}<span class="pct">${pct}%</span>${batteryIcon(pct)}</span>`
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
        img.onerror = () => reject(new Error(`Failed to load ${id} animation frames`));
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
    el.setAttribute("aria-label", t("demo.popupAria", { product: product.title }));
    if (state.style === "card") {
      el.innerHTML = `
        <span class="popup-close" aria-hidden="true">${ICON_CLOSE}</span>
        <div class="popup-title">${product.title}</div>
        <div class="popup-status">${ICON_CHECK}<span>${t("demo.popupStatus")}</span></div>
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
      showLoading(t("demo.loading", { product: product.title }));
      try {
        img = await loadSprite(state.product);
      } catch (e) {
        if (token === applyToken) {
          sprites.delete(state.product);
          loadingEl.classList.add("is-error");
          loadingText.textContent = t("demo.loadError");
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

  onLanguageChange = () => {
    if (popup || loadingShown) applyState();
  };

  applyState();
})();
