#!/usr/bin/env node
/**
 * Vue SFC 编译校验（批量）：
 *   node scripts/sfc-check.mjs [file1.vue file2.vue ...]
 * 不传参数时自动扫描 src/views/bpm 与 src/components/flowComponents 下全部 .vue 文件。
 */
import { readFileSync, readdirSync, statSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { createRequire } from 'node:module';

const scriptDir = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(scriptDir, '..');
const require = createRequire(path.join(root, 'package.json'));
let sfc;
try {
  sfc = require('@vue/compiler-sfc');
} catch (e) {
  // pnpm 严格 node_modules 下 @vue/compiler-sfc 可能未提升到顶层，回退到 .pnpm 目录解析
  const pnpmDir = path.join(root, 'node_modules', '.pnpm');
  const pkgDir = readdirSync(pnpmDir).find((name) => name.startsWith('@vue+compiler-sfc@'));
  if (!pkgDir) {
    throw new Error('未找到 @vue/compiler-sfc，请先安装前端依赖');
  }
  sfc = require(path.join(pnpmDir, pkgDir, 'node_modules', '@vue', 'compiler-sfc'));
}
const { parse, compileTemplate, compileScript } = sfc;

const collectVue = (dir, out) => {
  let entries = [];
  try {
    entries = readdirSync(dir);
  } catch (e) {
    return;
  }
  for (const name of entries) {
    const full = path.join(dir, name);
    const st = statSync(full);
    if (st.isDirectory()) {
      collectVue(full, out);
    } else if (name.endsWith('.vue')) {
      out.push(full);
    }
  }
};

let files = process.argv.slice(2);
if (!files.length) {
  files = [];
  collectVue(path.join(root, 'src/views/bpm'), files);
  collectVue(path.join(root, 'src/components/flowComponents'), files);
}

let bad = 0;
for (const f of files) {
  const src = readFileSync(f, 'utf8');
  const { descriptor, errors } = parse(src, { filename: f });
  if (errors.length) {
    console.log(`PARSE_ERR ${f}: ${errors.map((e) => e.message).join('; ')}`);
    bad++;
    continue;
  }
  let tplErr = [];
  if (descriptor.template) {
    const r = compileTemplate({
      source: descriptor.template.content,
      filename: f,
      id: 'x',
      compilerOptions: { expressionPlugins: ['typescript'] },
    });
    if (r.errors.length) tplErr = r.errors.map((e) => e.message || e);
  }
  let scriptErr = [];
  try {
    compileScript(descriptor, { id: 'x', isProd: false });
  } catch (e) {
    scriptErr.push(e.message);
  }
  if (tplErr.length || scriptErr.length) {
    console.log(`ERR ${f}: tpl=${tplErr.join(' | ')} script=${scriptErr.join(' | ')}`);
    bad++;
  }
}
console.log(`TOTAL ${files.length} BAD ${bad}`);
if (bad > 0) {
  process.exit(1);
}
