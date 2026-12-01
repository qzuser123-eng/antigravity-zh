// antigravity-zh: 把 payload.js 送进 Antigravity 主进程（macOS / Windows 通用）。
// 用法: <Antigravity 可执行文件> (以 ELECTRON_RUN_AS_NODE=1 运行) inject.mjs <主进程 PID>
//
// 步骤：让主进程打开 Node 调试接口（只监听 127.0.0.1:9229；macOS 发 SIGUSR1，
//      Windows 用 Node 自带的 process._debugProcess，效果相同）
//      → 确认连上的是目标进程 → 执行 payload.js → 立刻关闭调试接口。
import { readFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { join } from 'node:path';

const pid = Number(process.argv[2]);
if (!Number.isInteger(pid) || pid <= 0) { console.error('usage: inject.mjs <pid>'); process.exit(2); }
const payload = readFileSync(join(homedir(), '.antigravity-zh', 'payload.js'), 'utf8');
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const log = (...a) => console.log(new Date().toISOString(), 'pid', pid, ...a);

try {
  if (process.platform === 'win32') process._debugProcess(pid);
  else process.kill(pid, 'SIGUSR1');
} catch (e) { log('cannot open inspector yet:', e.message); process.exit(1); }
let wsUrl;
for (let i = 0; i < 50 && !wsUrl; i++) {
  await sleep(200);
  try {
    const list = await (await fetch('http://127.0.0.1:9229/json/list')).json();
    const t = list.find((x) => x.type === 'node');
    if (t) wsUrl = t.webSocketDebuggerUrl;
  } catch {}
}
if (!wsUrl) { log('inspector not available (port 9229 busy?)'); process.exit(1); }

const ws = new WebSocket(wsUrl);
let id = 0;
const pending = new Map();
const call = (method, params = {}) => new Promise((res) => {
  const i = ++id; pending.set(i, res); ws.send(JSON.stringify({ id: i, method, params }));
});
ws.onmessage = (ev) => {
  const m = JSON.parse(ev.data);
  if (m.id && pending.has(m.id)) { pending.get(m.id)(m); pending.delete(m.id); }
};
await new Promise((r, j) => { ws.onopen = r; ws.onerror = j; });
const closeInspector = () => ws.send(JSON.stringify({ id: ++id, method: 'Runtime.evaluate', params: { expression: "process.getBuiltinModule('inspector').close()" } }));

const who = await call('Runtime.evaluate', { expression: 'process.pid', returnByValue: true });
if (who.result?.result?.value !== pid) {
  log('port 9229 belongs to another process, abort');
  ws.close();
  process.exit(1);
}
const r = await call('Runtime.evaluate', { expression: payload, returnByValue: true });
log(JSON.stringify(r.result?.result?.value ?? r.result?.exceptionDetails?.exception?.description ?? r));
closeInspector();
setTimeout(() => { ws.close(); process.exit(0); }, 300);
