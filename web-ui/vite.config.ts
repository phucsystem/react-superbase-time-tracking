import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'

// https://vitejs.dev/config/
export default defineConfig({
  plugins: [react()],
  server: {
    host: true,
    port: 5173,
    proxy: {
      '/api/rest/v1': {
        target: 'http://supabase-rest:3000',
        changeOrigin: true,
        rewrite: (path) => path.replace(/^\/api\/rest\/v1/, ''),
      },
      '/api/auth/v1': {
        target: 'http://supabase-auth:9999',
        changeOrigin: true,
        rewrite: (path) => path.replace(/^\/api\/auth\/v1/, ''),
      },
    },
  },
})