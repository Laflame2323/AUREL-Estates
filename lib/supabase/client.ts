import { createClient, type SupabaseClient } from "@supabase/supabase-js";
let browserClient: SupabaseClient | null = null;
export function createSupabaseBrowserClient() {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const key = process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY;
  if (!url || !key) throw new Error("The property database is not connected yet. Add the Supabase URL and publishable key to the deployment environment.");
  if (!browserClient) browserClient = createClient(url, key);
  return browserClient;
}
