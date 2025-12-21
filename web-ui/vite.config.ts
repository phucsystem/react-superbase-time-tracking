import { defineConfig, loadEnv } from 'vite'
import react from '@vitejs/plugin-react'

// https://vitejs.dev/config/
export default defineConfig(({ mode }) => {
  // Load env file based on `mode` in the current working directory.
  const env = loadEnv(mode, process.cwd(), '')

  // Check if using Supabase Cloud (URL contains supabase.co)
  const isSupabaseCloud = env.VITE_SUPABASE_URL?.includes('supabase.co')

  return {
    plugins: [react()],
    server: {
      host: true,
      port: 5173,
      // Only use proxy for self-hosted Supabase (localhost)
      // When using Supabase Cloud, Supabase JS client connects directly
      proxy: isSupabaseCloud ? undefined : {
        '/api/rest/v1': {
          target: 'http://supabase-rest:3000',
          changeOrigin: true,
          rewrite: (path: string) => path.replace(/^\/api\/rest\/v1/, ''),
        },
        '/api/auth/v1': {
          target: 'http://supabase-auth:9999',
          changeOrigin: true,
          rewrite: (path: string) => path.replace(/^\/api\/auth\/v1/, ''),
        },
      },
    },
  }
})