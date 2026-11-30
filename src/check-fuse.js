// 读取 Electron fuse：EnableNodeCliInspectArguments（是否允许运行时打开调试接口）。
// 输出 1 = 允许，0 = 关闭，? = 没找到。用法: check-fuse.js <含 fuse 的二进制>
'use strict';
const d = require('fs').readFileSync(process.argv[2]);
const s = Buffer.from('dL7pKGdnNz796PbbjQWNKmHXBZaB9tsX');
const i = d.indexOf(s);
console.log(i < 0 ? '?' : String.fromCharCode(d[i + s.length + 2 + 3]));
