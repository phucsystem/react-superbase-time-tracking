import { createClient } from '@supabase/supabase-js'

// Use environment variable for Supabase URL
// - Supabase Cloud: https://xxx.supabase.co (direct connection)
// - Self-hosted: http://localhost:5173/api (via Vite proxy)
const supabaseUrl = import.meta.env.VITE_SUPABASE_URL || ''
const supabaseAnonKey = import.meta.env.VITE_SUPABASE_ANON_KEY || ''

if (!supabaseUrl || !supabaseAnonKey) {
  throw new Error('Missing Supabase environment variables. Please check your .env file.')
}

export const supabase = createClient(supabaseUrl, supabaseAnonKey)