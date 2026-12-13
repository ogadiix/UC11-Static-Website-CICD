import { existsSync, readFileSync, readdirSync } from 'fs';
import { join, resolve } from 'path';
import assert from 'node:assert/strict';

const root = resolve(process.cwd());
const distDir = join(root, 'dist');
const indexPath = join(distDir, 'index.html');

assert.ok(existsSync(join(root, 'website/index.html')), 'website/index.html must exist');
assert.ok(existsSync(join(root, 'website/js/config.js')), 'website/js/config.js must exist');
assert.ok(existsSync(join(root, 'website/js/main.js')), 'website/js/main.js must exist');
assert.ok(existsSync(join(root, 'website/css/styles.css')), 'website/css/styles.css must exist');

if (existsSync(indexPath)) {
  const builtHtml = readFileSync(indexPath, 'utf8');
  assert.ok(builtHtml.length > 500, 'dist/index.html must not be empty');
  assert.ok(!builtHtml.includes('<!--'), 'dist/index.html should have HTML comments minified out');
  const assetsDir = join(distDir, 'assets');
  assert.ok(existsSync(assetsDir), 'dist/assets directory must exist');
  const assets = readdirSync(assetsDir);
  assert.ok(assets.some((f) => f.endsWith('.js')), 'Minified JS bundle must exist in dist/assets');
  assert.ok(assets.some((f) => f.endsWith('.css')), 'Minified CSS bundle must exist in dist/assets');
  console.log('Tests passed: source files and minified dist/ build artifacts verified.');
} else {
  console.log('Tests passed: source files verified (run npm run build to generate dist/).');
}
