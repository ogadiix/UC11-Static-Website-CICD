import { readFileSync, readdirSync, statSync } from 'fs';
import { join, resolve } from 'path';

const root = resolve(process.cwd());
const websiteDir = join(root, 'website');

const errors = [];

function walk(dir) {
  const files = [];
  for (const entry of readdirSync(dir)) {
    const full = join(dir, entry);
    if (statSync(full).isDirectory()) {
      files.push(...walk(full));
    } else {
      files.push(full);
    }
  }
  return files;
}

const html = readFileSync(join(websiteDir, 'index.html'), 'utf8');

const requiredIds = [
  'home',
  'about',
  'faculty',
  'courses',
  'labs',
  'research',
  'events',
  'contact',
  'env-bar',
  'env-badge',
  'meta-version',
];

for (const id of requiredIds) {
  if (!html.includes(`id="${id}"`)) {
    errors.push(`Missing required element id="${id}" in website/index.html`);
  }
}

if (!html.includes('lang="en"')) {
  errors.push('Missing lang="en" on <html>');
}

if (!html.includes('skip-link')) {
  errors.push('Missing skip-to-content accessibility link');
}

const secretPatterns = [/AKIA[0-9A-Z]{16}/, /aws_secret_access_key\s*=/i];
for (const file of walk(websiteDir)) {
  if (/\.(html|css|js)$/i.test(file)) {
    const content = readFileSync(file, 'utf8');
    for (const pattern of secretPatterns) {
      if (pattern.test(content)) {
        errors.push(`Potential secret pattern found in ${file}`);
      }
    }
  }
}

if (errors.length > 0) {
  console.error('Lint failed:\n' + errors.map((e) => ` - ${e}`).join('\n'));
  process.exit(1);
}

console.log('Lint passed: all 8 sections, accessibility landmarks, and secret checks OK.');
