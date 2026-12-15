import { defineConfig, loadEnv } from 'vite'
import react from '@vitejs/plugin-react'
import basicSsl from '@vitejs/plugin-basic-ssl'
import path from 'path'

export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, process.cwd(), '')
  const useHttps = env.VITE_DISABLE_SSL !== 'true'
  const port = Number(env.VITE_PORT || 5173)
  const apiTarget = env.VITE_API_TARGET || 'http://localhost:8080'

  return {
    plugins: useHttps ? [react(), basicSsl()] : [react()],
    resolve: { alias: { '@': path.resolve(__dirname, './src') } },
    server: {
      port,
      host: true,
      allowedHosts: true,
      proxy: {
        '/api': { target: apiTarget, changeOrigin: true, secure: false }
      }
    },
    build: {
      outDir: 'dist',
      sourcemap: false,
      rollupOptions: {
        output: {
          manualChunks: {
            vendor: ['react','react-dom','react-router-dom'],
            redux: ['@reduxjs/toolkit','react-redux'],
            charts: ['recharts'],
            utils: ['date-fns','axios']
          }
        }
      }
    }
  }
})
