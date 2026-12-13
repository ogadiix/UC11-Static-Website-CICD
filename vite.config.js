import { defineConfig } from 'vite';
import { resolve } from 'path';

/**
 * Lightweight Vite plugin to minify HTML output in production builds
 * without external plugin compatibility issues.
 */
function minifyHtmlPlugin() {
  return {
    name: 'minify-html',
    enforce: 'post',
    transformIndexHtml(html, ctx) {
      if (ctx.server) return html;
      return html
        .replace(/<!--[\s\S]*?-->/g, '')
        .replace(/>\s+</g, '><')
        .replace(/\s{2,}/g, ' ')
        .trim();
    },
  };
}

export default defineConfig({
  root: resolve(__dirname, 'website'),
  envDir: __dirname,
  base: './',
  plugins: [minifyHtmlPlugin()],
  build: {
    outDir: resolve(__dirname, 'dist'),
    emptyOutDir: true,
    minify: 'esbuild',
    cssMinify: 'esbuild',
    sourcemap: false,
    rollupOptions: {
      input: {
        main: resolve(__dirname, 'website/index.html'),
      },
    },
  },
  server: {
    port: 5173,
    open: false,
  },
});
