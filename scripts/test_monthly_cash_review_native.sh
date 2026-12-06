#!/usr/bin/env bash
set -euo pipefail
# Requires a new fixture container created by the workflow. It is never given a database URL.
container_id="$1"
parity_sql="$2"
[[ "$container_id" =~ ^[a-f0-9]{64}$ ]]
[[ "$(docker inspect -f '{{.Config.Image}}' "$container_id")" == 'postgres:17.12-bookworm' ]]
psql_fixture() {
  docker exec -i "$container_id" psql -U vsp_fixture -d vsp_rewards_fixture -X -Atq -v ON_ERROR_STOP=1 "$@"
}
[[ "$(psql_fixture -c "SELECT current_database() = 'vsp_rewards_fixture' AND to_regclass('public.competition_seasons') IS NULL")" == t ]]
psql_fixture -c 'SELECT version()'
psql_fixture < scripts/fixtures/monthly_cash_review_native.sql
psql_fixture < "$parity_sql"

# Install only the actual legacy closer from the source migration, not deployment schedules or awards data.
python3 - <<'LEGACY_SQL' | psql_fixture
from pathlib import Path
p = Path("supabase/migrations/20261126050000_gamification_seasons_xp_ranking_shields.sql").read_text()
start = p.index("CREATE OR REPLACE FUNCTION public.close_monthly_ranking_period(")
end = p.index("$$;", p.index("AS $$", start) + len("AS $$"))
print(p[start:end + 3])
LEGACY_SQL
legacy_hash="$(psql_fixture -c "SELECT md5(pg_get_functiondef('public.close_monthly_ranking_period(text)'::regprocedure))")"
psql_fixture < supabase/migrations/20261206000300_vsp_monthly_cash_rewards_review.sql
[[ "$legacy_hash" == "$(psql_fixture -c "SELECT md5(pg_get_functiondef('public.close_monthly_ranking_period(text)'::regprocedure))")" ]]
[[ "$(psql_fixture -c "SELECT vsp_monthly_reward_review.freeze_snapshot('2020-01','Aswan')->>'error'")" == MONTHLY_REVIEW_DISABLED ]]
psql_fixture <<'SQL'
INSERT INTO vsp_monthly_reward_review.review_periods (month_key,governorate_key,season_id,budget_cap_egp,review_enabled)
VALUES ('2020-01','aswan','11111111-1111-1111-1111-111111111111',1450,true);
SQL

tmp="$(mktemp -d)"
pid1=''
pid2=''
cleanup() {
  [[ -z "$pid1" ]] || kill "$pid1" 2>/dev/null || true
  [[ -z "$pid2" ]] || kill "$pid2" 2>/dev/null || true
  rm -rf "$tmp"
}
trap cleanup EXIT
mkfifo "$tmp/first.sql"
psql_fixture < "$tmp/first.sql" > "$tmp/first.log" 2>&1 &
pid1=$!
exec 3>"$tmp/first.sql"
printf '%s\n' "SET application_name = 'vsp_rewards_fixture_a';" 'BEGIN;' \
  "SELECT vsp_monthly_reward_review.freeze_snapshot('2020-01',' Aswan ');" '\echo FIRST_FROZEN' >&3
first_ready=''
for i in {1..100}; do
  first_ready="$(psql_fixture -c "SELECT EXISTS(SELECT 1 FROM pg_stat_activity WHERE application_name='vsp_rewards_fixture_a' AND state='idle in transaction' AND query LIKE 'SELECT vsp_monthly_reward_review.freeze_snapshot%')")"
  if [[ "$first_ready" == t ]]; then break; fi
  kill -0 "$pid1"
  sleep 0.1
done
[[ "$first_ready" == t ]] || { cat "$tmp/first.log"; exit 1; }

psql_fixture > "$tmp/second.log" 2>&1 <<'SQL' &
SET application_name = 'vsp_rewards_fixture_b';
SET statement_timeout = '20s';
SELECT vsp_monthly_reward_review.freeze_snapshot('2020-01','ASWAN');
SQL
pid2=$!
blocked=''
for i in {1..100}; do
  blocked="$(psql_fixture -c "SELECT EXISTS(SELECT 1 FROM pg_stat_activity WHERE application_name='vsp_rewards_fixture_b' AND wait_event_type='Lock')")"
  if [[ "$blocked" == t ]]; then break; fi
  kill -0 "$pid2"
  sleep 0.1
done
[[ "$blocked" == t ]] || { cat "$tmp/first.log" "$tmp/second.log"; exit 1; }
printf '%s\n' 'COMMIT;' '\q' >&3
exec 3>&-
wait "$pid1" || { cat "$tmp/first.log"; exit 1; }
pid1=''
wait "$pid2" || { cat "$tmp/second.log"; exit 1; }
pid2=''

python3 - "$tmp/first.log" "$tmp/second.log" <<'PYTHON'
import json, sys
from pathlib import Path
def result(path):
    return json.loads(next(line for line in Path(path).read_text().splitlines() if line.startswith("{")))
first, second = (result(p) for p in sys.argv[1:])
assert first["success"] is True and first["replayed"] is False and first["review_only"] is True
assert second["success"] is True and second["replayed"] is True and second["review_only"] is True
assert first["cash_total_egp"] == second["cash_total_egp"] == 1450
assert first["rows"] == second["rows"]
assert [r["rank"] for r in first["rows"]] == list(range(1,11))
assert [r["cash_egp"] for r in first["rows"]] == [400,200,150,100,100,100,100,100,100,100]
PYTHON
[[ "$(psql_fixture -c 'SELECT count(*) FROM vsp_monthly_reward_review.frozen_snapshots')" == 1 ]]
[[ "$(psql_fixture -c 'SELECT count(*) FROM public.monthly_champion_awards')" == 0 ]]

# The old closer is intentionally still active in the supplied source; test only in this fixture.
[[ "$(psql_fixture -c "SELECT public.close_monthly_ranking_period('2020-02')->>'awards_issued'")" == 1 ]]
[[ "$(psql_fixture -c "SELECT public.close_monthly_ranking_period('2020-02')->>'awards_issued'")" == 0 ]]
[[ "$(psql_fixture -c "SELECT public.close_monthly_ranking_period('2020-01')->>'awards_issued'")" == 1 ]]
[[ "$(psql_fixture -c "SELECT vsp_monthly_reward_review.freeze_snapshot('2020-01','Aswan')->>'error'")" == LEGACY_AWARD_OVERLAP ]]
[[ "$(psql_fixture -c "SELECT count(*) FROM public.monthly_champion_awards WHERE final_rank=1 AND status='issued'")" == 2 ]]
[[ "$(psql_fixture -c 'SELECT count(*) FROM vsp_monthly_reward_review.frozen_snapshots')" == 1 ]]
[[ "$(psql_fixture -c "SELECT to_regclass('public.season_reward_entitlements') IS NULL")" == t ]]
echo 'PASS: native two-session row-lock/replay; one review snapshot; legacy closer unchanged; overlap blocks replay; no payable entitlements.'
