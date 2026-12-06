import { readFile } from 'node:fs/promises';
import assert from 'node:assert/strict';
import { PGlite } from '@electric-sql/pglite';

const db = new PGlite();
const a = '00000000-0000-4000-8000-000000000001';
const b = '00000000-0000-4000-8000-000000000002';
const ar = 'a'.repeat(64);
const en = 'b'.repeat(64);
const digest2 = 'c'.repeat(64);
const fixture = 'test-terms-not-published';
const second = 'test-terms-release-2';
try {
  await db.exec(`
    CREATE SCHEMA auth;
    CREATE ROLE anon; CREATE ROLE authenticated; CREATE ROLE service_role;
    CREATE TABLE auth.users(id uuid PRIMARY KEY);
    CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS
      $$ SELECT nullif(current_setting('test.uid', true), '')::uuid $$;
    INSERT INTO auth.users VALUES ('${a}'), ('${b}');
  `);
  await db.exec(await readFile(new URL(
    '../../supabase/migrations/20261206022000_record_versioned_terms_acceptance.sql', import.meta.url
  ), 'utf8'));
  const as = (role, uid, cb) => db.transaction(async (tx) => {
    await tx.exec('SET LOCAL ROLE ' + role);
    await tx.query("SELECT set_config('test.uid', $1, true)", [uid ?? '']);
    return cb(tx);
  });
  const offer = (uid, locale = 'ar', role = 'authenticated') => as(role, uid, async (tx) => (
    await tx.query('SELECT public.get_vsp_terms_offer($1) r', [locale])
  ).rows[0].r);
  const accept = (uid, release = fixture, locale = 'ar', digest = ar) => as('authenticated', uid, async (tx) => (
    await tx.query('SELECT public.record_vsp_terms_acceptance($1, $2, $3) r', [release, locale, digest])
  ).rows[0].r);
  assert.deepEqual(await offer(a), { status: 'unavailable' }, 'no release should be seeded');
  await assert.rejects(offer(null), { code: '42501' });
  await assert.rejects(offer(null, 'ar', 'anon'), { code: '42501' });
  await assert.rejects(offer(a, 'ar', 'service_role'), { code: '42501' });
  await assert.rejects(offer(a, 'unknown'), { code: '22023' });
  await assert.rejects(as('authenticated', a, tx => tx.query('SELECT * FROM public.vsp_terms_acceptances')), { code: '42501' });
  await assert.rejects(as('authenticated', a, tx => tx.query("UPDATE public.vsp_terms_releases SET state='current'")), { code: '42501' });
  assert.deepEqual(await accept(a), { status: 'document_mismatch' });
  await db.query("INSERT INTO vsp_terms_releases(release_id) VALUES($1),($2)", [fixture, second]);
  await db.query(`INSERT INTO vsp_terms_documents VALUES
    ($1, 'ar', 'https://policy.invalid/exact/ar', $3),
    ($1, 'en', 'https://policy.invalid/exact/en', $4),
    ($2, 'ar', 'https://policy.invalid/next/ar', $5)`,
  [fixture, second, ar, en, digest2]);
  assert.deepEqual(await offer(a), { status: 'unavailable' });
  assert.deepEqual(await accept(a), { status: 'refresh_required' }, 'draft cannot produce a receipt');
  await db.query("UPDATE vsp_terms_releases SET state='current',published_at=now() + INTERVAL '1 hour' WHERE release_id=$1", [fixture]);
  assert.deepEqual(await accept(a), { status: 'refresh_required' }, 'future release cannot produce a receipt');
  await db.query("UPDATE vsp_terms_releases SET published_at=now() WHERE release_id=$1", [fixture]);
  assert.equal((await offer(a)).already_accepted, false);
  assert.equal((await offer(a)).document_sha256, ar);
  assert.deepEqual(await accept(a, fixture, 'ar', en), { status: 'document_mismatch' });
  assert.deepEqual(await accept(a, fixture, 'en', ar), { status: 'document_mismatch' });
  const receipt = await accept(a);
  assert.equal(receipt.status, 'accepted');
  assert.equal(receipt.locale, 'ar');
  assert.equal(receipt.document_sha256, ar);
  assert.ok(Number.isFinite(Date.parse(receipt.accepted_at)));
  assert.deepEqual(await accept(a, fixture, 'en', en), receipt, 'first explicit receipt is immutable across retries and localization');
  assert.equal((await offer(a, 'en')).already_accepted, true);
  assert.equal((await offer(b)).already_accepted, false, 'no other account acceptance inferred');
  await db.query("UPDATE vsp_terms_releases SET state='retired' WHERE release_id=$1", [fixture]);
  await db.query("UPDATE vsp_terms_releases SET state='current',published_at=now() WHERE release_id=$1", [second]);
  assert.deepEqual(await accept(a), receipt, 'legitimate replay of previous confirmed receipt survives publication change');
  assert.deepEqual(await accept(b), { status: 'refresh_required' }, 'new receipt must target current version');
  assert.deepEqual(await offer(b,'en'), { status: 'unavailable' }, 'do not silently show content in wrong language');
  assert.equal((await offer(a)).already_accepted, false);
  assert.equal((await accept(a,second,'ar',digest2)).status, 'accepted');
  assert.equal((await db.query('SELECT count(*)::int n FROM vsp_terms_acceptances')).rows[0].n, 2);
  await db.query('DELETE FROM auth.users WHERE id=$1', [a]);
  assert.equal((await db.query('SELECT count(*)::int n FROM vsp_terms_acceptances')).rows[0].n, 0);
  assert.equal((await db.query('SELECT count(*)::int n FROM vsp_terms_documents')).rows[0].n, 3);
  console.log('PASS: no seeded release, session-bound access, pinned digest, stale rejection, durable idempotent receipts and synthetic account erasure.');
} finally {
  await db.close();
}
