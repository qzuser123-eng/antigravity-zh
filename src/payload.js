// antigravity-zh-mac: runs inside Antigravity's main (Electron browser) process.
// 在 Antigravity 主进程里执行一次，之后：
//   1. 每个窗口 / 框架加载时注入网页汉化脚本（zh-web.js，社区词库 + 翻译引擎）
//   2. 菜单栏、右键菜单、托盘菜单、系统弹窗在显示前翻译（zh-main-dict.json）
// 不修改 Antigravity 的任何文件，也不改它内部的数据（它会按英文菜单名查找菜单项）。
(() => {
  const g = globalThis;
  if (g.__agzInstalled) return 'already';
  const req = process.getBuiltinModule('module').createRequire(process.execPath);
  const { app, webContents, Menu, dialog } = req('electron');
  const fs = req('fs'), path = req('path'), os = req('os');
  const dir = path.join(os.homedir(), '.antigravity-zh');
  const cache = {};
  const read = (f) => {
    if (cache[f] === undefined) {
      try { cache[f] = fs.readFileSync(path.join(dir, f), 'utf8'); } catch { cache[f] = null; }
    }
    return cache[f];
  };

  // ---------- 主进程：菜单 / 弹窗 ----------
  let mainStatus = 'main:off';
  try {
    const dict = JSON.parse(read('zh-main-dict.json') || '{}');
    const L = new Map();
    for (const [k, v] of Object.entries(dict)) {
      const lk = k.trim().toLowerCase();
      if (!L.has(lk)) L.set(lk, v);
    }
    const CJK = /[㐀-鿿]/;
    const tr = (s) => {
      if (typeof s !== 'string' || !s.trim() || CJK.test(s)) return s;
      const t = s.trim();
      let hit = L.get(t.toLowerCase());
      if (hit === undefined) {
        const m = /^(.*?)(…|\.\.\.)$/.exec(t);
        if (m) { const h = L.get(m[1].trim().toLowerCase()); if (h !== undefined) hit = h + m[2]; }
      }
      return hit === undefined ? s : s.replace(t, () => hit);
    };
    g.__agzTr = tr;

    // Electron 每次显示菜单时都会通过这些方法向 JS 询问显示文字；只在这里返回中文。
    const P = Menu.prototype;
    for (const fn of ['_getLabelForCommandId', '_getSecondaryLabelForCommandId', '_getAccessibilityLabelForCommandId']) {
      const orig = P[fn];
      if (typeof orig === 'function') P[fn] = function (...a) { return tr(orig.apply(this, a)); };
    }
    const origTip = P.setToolTip;
    if (typeof origTip === 'function') P.setToolTip = function (i, t) { return origTip.call(this, i, tr(t)); };
    const am = Menu.getApplicationMenu();
    if (am) Menu.setApplicationMenu(am); // 让系统菜单栏按新文字重建一次

    // 系统弹窗：只翻译显示文字，按钮顺序不变，所以 Antigravity 的判断逻辑不受影响。
    const trOpts = (o) => {
      if (!o || typeof o !== 'object') return o;
      const r = { ...o };
      for (const k of ['title', 'message', 'detail', 'checkboxLabel', 'buttonLabel', 'nameFieldLabel']) {
        if (typeof r[k] === 'string') r[k] = tr(r[k]);
      }
      if (Array.isArray(r.buttons)) r.buttons = r.buttons.map(tr);
      return r;
    };
    for (const fn of ['showMessageBox', 'showMessageBoxSync', 'showOpenDialog', 'showOpenDialogSync', 'showSaveDialog', 'showSaveDialogSync']) {
      const orig = dialog[fn];
      if (typeof orig !== 'function') continue;
      dialog[fn] = function (...a) {
        const i = (a[0] && typeof a[0].isDestroyed === 'function') ? 1 : 0; // 第一个参数可能是窗口
        a[i] = trOpts(a[i]);
        return orig.apply(this, a);
      };
    }
    const origErr = dialog.showErrorBox;
    if (typeof origErr === 'function') dialog.showErrorBox = function (t, c) { return origErr.call(this, tr(t), tr(c)); };
    mainStatus = 'main:on ' + L.size;
  } catch (e) {
    mainStatus = 'main:error ' + (e && e.message);
  }

  // ---------- 网页界面 ----------
  const inject = (wc) => {
    if (!wc || wc.isDestroyed()) return;
    const code = read('zh-web.js');
    if (!code) return;
    let frames = [];
    try { frames = wc.mainFrame.framesInSubtree; } catch { return; }
    for (const f of frames) {
      try { f.executeJavaScript(code).catch(() => {}); } catch {}
    }
  };
  g.__agzHooked = new WeakSet();
  const hook = (wc) => {
    if (g.__agzHooked.has(wc)) return;
    g.__agzHooked.add(wc);
    wc.on('dom-ready', () => inject(wc));
    wc.on('did-frame-finish-load', () => inject(wc));
    inject(wc);
  };
  webContents.getAllWebContents().forEach(hook);
  app.on('web-contents-created', (_e, wc) => hook(wc));

  g.__agzInstalled = true;
  return 'ok ' + mainStatus + ' webContents=' + webContents.getAllWebContents().length + ' electron=' + process.versions.electron;
})()
