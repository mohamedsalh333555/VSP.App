// Run on an isolated embedded Postgres only: install @electric-sql/pglite@0.3.15
// in a disposable folder (or set PGLITE_TEST_MODULE to its absolute dist/index.js).
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
const { PGlite } = await import(process.env.PGLITE_TEST_MODULE ?? "@electric-sql/pglite");
const db = new PGlite();
const migrations = (name) => readFileSync(new URL("../migrations/" + name, import.meta.url), "utf8");

try {
  await db.exec(`
    CREATE ROLE anon;
    CREATE ROLE authenticated;
    CREATE ROLE service_role BYPASSRLS;
    CREATE SCHEMA storage;
    GRANT USAGE ON SCHEMA storage TO anon, authenticated, service_role;
    CREATE TABLE storage.buckets (
      id text PRIMARY KEY, name text, public boolean, file_size_limit bigint, allowed_mime_types text[]
    );
    CREATE TABLE storage.objects (id int GENERATED ALWAYS AS IDENTITY, bucket_id text, name text);
    ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;
    GRANT SELECT, INSERT, UPDATE, DELETE ON storage.objects TO anon, authenticated, service_role;
    CREATE POLICY legacy_allow ON storage.objects FOR ALL TO authenticated USING (true) WITH CHECK (true);
    INSERT INTO storage.buckets VALUES ('owner_documents','owner_documents',false,null,null),
      ('profile-pictures','profile-pictures',true,null,null), ('stadium-images','stadium-images',true,null,null);
    CREATE TABLE public.users (id uuid, additional_data jsonb, profile_image_url text);
    GRANT SELECT ON public.users TO service_role;
    CREATE TABLE public.stadiums (images text[], owner_id uuid);
    GRANT SELECT ON public.stadiums TO service_role;
  `);
  await db.exec(migrations("20261208140951_image_storage_gateway.sql"));
  const actor = "7d6a64cb-046e-4191-8990-ac4caed60656";
  const path = actor + "/avatar/" + actor + ".webp";
  const origin = "https://aaaaaaaaaaaaaaaaaaaa.supabase.co/storage/v1/object/public/";
  const url = origin + "profile-pictures/" + path;
  await db.exec("SET ROLE authenticated");
  await assert.rejects(db.query("SELECT public.vsp_reserve_image_upload($1, $2, $3, $4)", ["profile-pictures", path, actor, url]), /permission denied/);
  await db.exec("RESET ROLE; SET ROLE service_role");
  assert.equal((await db.query("SELECT public.vsp_reserve_image_upload($1, $2, $3, $4) AS ok", ["profile-pictures", path, actor, url])).rows[0].ok, true);
  assert.equal((await db.query("SELECT public.vsp_image_can_remove($1, $2) AS ok", ["profile-pictures", "unknown.webp"])).rows[0].ok, false);
  assert.equal((await db.query("SELECT public.vsp_image_can_remove($1, $2) AS ok", ["profile-pictures", path])).rows[0].ok, true);
  await db.exec("RESET ROLE");
  await db.query("INSERT INTO public.users (id, additional_data) VALUES ($1, $2)", [actor, JSON.stringify({ image: "https://demo.example/" + path })]);
  await db.exec("SET ROLE service_role");
  assert.equal((await db.query("SELECT public.vsp_image_can_remove($1, $2) AS ok", ["profile-pictures", path])).rows[0].ok, false);
  for (let i = 1; i < 31; i++) {
    assert.equal((await db.query("SELECT public.vsp_reserve_image_upload($1, $2, $3, $4) AS ok", ["profile-pictures", path + i, actor, url + i])).rows[0].ok, i < 30);
  }
  await db.exec("RESET ROLE");
  await db.exec(migrations("20261208141133_image_storage_require_gateway.sql"));
  assert.equal((await db.query("SELECT public FROM storage.buckets WHERE id = 'owner_documents'")).rows[0].public, false);
  await db.exec("SET ROLE authenticated");
  for (const bucket of ["profile-pictures", "stadium-images", "banners", "owner_documents"]) {
    await assert.rejects(db.query("INSERT INTO storage.objects (bucket_id, name) VALUES ($1, 'example')", [bucket]), /row-level security/);
  }
  await db.exec("INSERT INTO storage.objects (bucket_id, name) VALUES ('other-bucket', 'untouched')");
  await db.exec("RESET ROLE");
  await db.query("UPDATE public.vsp_image_uploads SET ready_at=now() WHERE canonical_url = $1", [url + 1]);
  await assert.rejects(db.query("UPDATE public.users SET profile_image_url=$1 WHERE id=$2", [url.replace("aaaaaaaaaaaaaaaaaaaa", "bbbbbbbbbbbbbbbbbbbb"), actor]), /image_reference_not_verified/);
  await assert.rejects(db.query("UPDATE public.users SET profile_image_url=$1 WHERE id=$2", [url, actor]), /image_reference_not_verified/);
  await db.query("UPDATE public.users SET profile_image_url=$1 WHERE id=$2", [url + 1, actor]);
  await db.exec("SET ROLE service_role");
  assert.equal((await db.query("SELECT public.vsp_image_can_remove($1, $2) AS ok", ["profile-pictures", path + 1])).rows[0].ok, false);
  await db.exec("RESET ROLE");
  await db.query("UPDATE public.users SET profile_image_url=NULL WHERE id=$1", [actor]);
  await db.exec("SET ROLE service_role");
  assert.equal((await db.query("SELECT public.vsp_image_can_remove($1, $2) AS ok", ["profile-pictures", path + 1])).rows[0].ok, true);
  await db.exec("RESET ROLE");
  await assert.rejects(db.query("UPDATE public.users SET profile_image_url=$1 WHERE id=$2", [url + 1, actor]), /image_reference_not_verified/);
  await db.exec("SET ROLE service_role");
  await db.exec("INSERT INTO storage.objects (bucket_id, name) VALUES ('profile-pictures', 'validated')");
  await db.exec("SET ROLE authenticated");
  assert.equal((await db.query("SELECT count(*) AS n FROM storage.objects WHERE name = 'validated'")).rows[0].n, 1);
  assert.equal((await db.query("DELETE FROM storage.objects WHERE name = 'validated'")).affectedRows, 0);
  assert.equal((await db.query("UPDATE storage.objects SET name = 'changed' WHERE name = 'validated'")).affectedRows, 0);
  await assert.rejects(db.query("UPDATE storage.objects SET bucket_id = 'profile-pictures' WHERE name = 'untouched'"), /row-level security/);
  console.log("Gateway migrations, grants, reference checks, quota and Storage RLS passed in isolated Postgres.");
} finally {
  await db.close();
}
