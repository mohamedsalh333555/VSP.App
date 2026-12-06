import { readFile } from 'node:fs/promises';
import { PGlite } from '@electric-sql/pglite';

const migration = await readFile(new URL(
  '../../supabase/migrations/20261206015000_preserve_transactions_after_account_deletion.sql',
  import.meta.url,
), 'utf8');
const fixture = await readFile(new URL('./account_financial_retention.sql', import.meta.url), 'utf8');
const db = new PGlite();
try {
  // A fresh in-memory DB with fixture identities only, never an external URL.
  await db.exec(fixture.replace(/^\\ir .*$/gm, () => migration));
  console.log('Transaction retained after account deletion; isolation and reapply pass.');
} finally {
  await db.close();
}
