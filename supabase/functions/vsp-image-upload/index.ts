import { createClient } from "npm:@supabase/supabase-js@2.99.0";
import { imageHandler, type Services } from "./handler.ts";

Deno.serve(imageHandler((): Services => {
  const ref = Deno.env.get("DENO_DEPLOYMENT_ID")?.split("_")[0];
  const api = Deno.env.get("SUPABASE_URL");
  const key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!ref || !/^[a-z0-9]{20}$/.test(ref) || !api || !key || new URL(api).origin !== "https://" + ref + ".supabase.co") {
    throw new Error("image_project_mismatch");
  }
  const client = createClient(api, key, {
    auth: { autoRefreshToken: false, persistSession: false, detectSessionInUrl: false },
  });
  return {
    baseUrl: new URL(api).origin,
    async actor(token) {
      const { data, error } = await client.auth.getUser(token);
      if (error || !data.user || data.user.is_anonymous) return null;
      const { data: profile, error: profileError } = await client.from("users").select("role,is_blocked").eq("id", data.user.id).maybeSingle();
      if (profileError) throw profileError;
      if (!profile) return null;
      return { id: data.user.id, role: profile.role, blocked: profile.is_blocked === true };
    },
    async reserve(bucket, path, userId, url) {
      const { data, error } = await client.rpc("vsp_reserve_image_upload", { p_bucket: bucket, p_path: path, p_actor: userId, p_url: url });
      if (error) throw error;
      return data === true;
    },
    async upload(bucket, path, body, contentType, cacheControl) {
      const { error } = await client.storage.from(bucket).upload(path, body, { contentType, cacheControl, upsert: false });
      if (error) throw error;
    },
    async finalize(bucket, path) {
      const { data, error } = await client.from("vsp_image_uploads").update({ ready_at: new Date().toISOString() })
        .eq("bucket", bucket).eq("object_path", path).is("retired_at", null).select("bucket").maybeSingle();
      if (error || !data) throw new Error("image_finalization_failed");
    },
    async canRemove(bucket, path) {
      const { data, error } = await client.rpc("vsp_image_can_remove", { p_bucket: bucket, p_path: path });
      if (error) throw error;
      return data === true;
    },
    async remove(bucket, path) {
      const { error } = await client.storage.from(bucket).remove([path]);
      if (error) throw error;
    },
  };
}));
