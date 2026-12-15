// Admin panel build — a separate app from the public website, served at /sarthak.
// Its own entry (admin/index.html) is built into dist/admin/ after the website build.
// Nothing under admin/ is imported by the public site, so no admin code ships to visitors.
import tailwindcss from '@tailwindcss/vite';
import react from '@vitejs/plugin-react';
import path from 'path';
import { defineConfig } from 'vite';

export default defineConfig({
  root: path.resolve(__dirname, 'admin'),
  base: '/sarthak/',
  envDir: __dirname,
  // Separate dependency cache so the website and admin dev servers can run side by side
  cacheDir: path.resolve(__dirname, 'node_modules/.vite-admin'),
  publicDir: path.resolve(__dirname, 'admin/public'),
  plugins: [react(), tailwindcss()],
  build: {
    outDir: path.resolve(__dirname, 'dist/sarthak'),
    emptyOutDir: true,
  },
  server: {
    port: 5174,
    strictPort: true,
  },
  preview: {
    port: 4174,
  },
});
