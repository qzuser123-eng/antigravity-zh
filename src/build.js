// antigravity-zh-mac: 把社区词库组装成本机使用的汉化文件。
// 用法: build.js <社区词库目录，含 dictionary.js 和 dom-translator.js>
// 输出到 ~/.antigravity-zh/：
//   zh-web.js          网页界面汉化（社区翻译引擎 + 社区词库 + translations/cards.json）
//   zh-main-dict.json  菜单 / 弹窗词库（社区词库 + translations/menus.json，后者优先）
'use strict';
const fs = require('fs'), vm = require('vm'), path = require('path'), os = require('os');

const src = process.argv[2];
const out = path.join(os.homedir(), '.antigravity-zh');
const readJson = (f, fallback) => {
  try { return JSON.parse(fs.readFileSync(path.join(out, 'translations', f), 'utf8')); } catch { return fallback; }
};

// 词库在隔离环境里加载（拿不到 require / process / 文件系统），再逐条确认是纯文字
const ctx = { module: { exports: {} } };
vm.runInNewContext(fs.readFileSync(path.join(src, 'dictionary.js'), 'utf8'), ctx, { timeout: 5000 });
const { dictionary, coreWords } = ctx.module.exports;
for (const [name, obj] of [['dictionary', dictionary], ['coreWords', coreWords]]) {
  if (!obj || typeof obj !== 'object') throw new Error(name + ' 不是对象，停止');
  for (const [k, v] of Object.entries(obj)) {
    if (typeof v !== 'string') throw new Error(name + ' 含非文字条目: ' + k);
  }
}

// 推荐卡片等：只补社区词库里没有的
const lower = new Set(Object.keys(dictionary).map((k) => k.toLowerCase()));
let added = 0;
for (const [en, zh] of readJson('cards.json', [])) {
  if (!lower.has(en.toLowerCase())) { dictionary[en] = zh; added++; }
}

let tpl = fs.readFileSync(path.join(src, 'dom-translator.js'), 'utf8');
for (const ph of ['/* __AGY_DICTIONARY__ */ {}', '/* __AGY_CORE_WORDS__ */ {}']) {
  if (!tpl.includes(ph)) throw new Error('翻译引擎缺少占位符 ' + ph + '，可能上游格式变了');
}
tpl = tpl
  .replace('/* __AGY_DICTIONARY__ */ {}', () => JSON.stringify(dictionary))
  .replace('/* __AGY_CORE_WORDS__ */ {}', () => JSON.stringify(coreWords));
new vm.Script(tpl); // 语法检查

const menus = readJson('menus.json', {});
fs.writeFileSync(path.join(out, 'zh-web.js'), tpl);
fs.writeFileSync(path.join(out, 'zh-main-dict.json'), JSON.stringify({ ...dictionary, ...menus }));
console.log(`词条 ${Object.keys(dictionary).length}（社区词库外补充 ${added} 条），菜单补充 ${Object.keys(menus).length} 条`);
