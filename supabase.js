import { createClient } from "https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm";

// Supabase dashboard -> Project Settings -> API
const supabaseUrl = "https://saseoyjmhvtezfqxtzkd.supabase.co";
const supabaseAnonKey = "sb_publishable_JPeIgeAf8vf5lqV5DJ4MMw_UzXyjvYH";

if (
  supabaseUrl.includes("YOUR_PROJECT_ID") ||
  supabaseAnonKey.includes("YOUR_SUPABASE_ANON_KEY")
) {
  console.warn("Supabase URL/anon key is not configured in supabase.js yet.");
}

const supabase = createClient(supabaseUrl, supabaseAnonKey, {
  auth: {
    persistSession: false,
    autoRefreshToken: false
  }
});

async function getSetting(key) {
  const { data, error } = await supabase
    .from("settings")
    .select("value")
    .eq("key", key)
    .maybeSingle();

  if (error) throw error;
  return data?.value ?? null;
}

async function upsertSetting(key, value) {
  const { error } = await supabase
    .from("settings")
    .upsert({ key, value }, { onConflict: "key" });

  if (error) throw error;
}

function subscribeToTable(table, handler) {
  const channel = supabase
    .channel(`public:${table}:${crypto.randomUUID()}`)
    .on("postgres_changes", { event: "*", schema: "public", table }, handler)
    .subscribe();

  return () => {
    supabase.removeChannel(channel);
  };
}

function subscribeToSetting(key, handler) {
  const channel = supabase
    .channel(`public:settings:${key}:${crypto.randomUUID()}`)
    .on(
      "postgres_changes",
      {
        event: "*",
        schema: "public",
        table: "settings",
        filter: `key=eq.${key}`
      },
      handler
    )
    .subscribe();

  return () => {
    supabase.removeChannel(channel);
  };
}

export { supabase, getSetting, upsertSetting, subscribeToTable, subscribeToSetting };
