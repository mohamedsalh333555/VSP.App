# Monthly cash rewards: top ten

Approved schedule (EGP): 400, 200, 150, then 100 each for ranks 4–10. Total 1,450 for a full single-governorate monthly period, with no free-hour reward under this policy.

The new policy is opt-in: a future period uses `prize_config.policy = monthly_cash_top_ten_v1`, a budget cap of 1450, VSP funding, one month and one governorate. The migration does not insert or modify any period, snapshot, payment, or entitlement. A period without this marker preserves its original configuration. Existing free-hour entitlements are not revoked. The same schedule is used for canonical live/frozen previews and entitlement generation. Eligibility, duplicate protection, budget checks, and payout approval are not bypassed.

**Do not activate as part of this draft.** Before activation, unify monthly mobile standings and award review on the official ranking result, implement points → wins → head-to-head → fewest games, confirm how a remaining exact tie affecting prizes is handled, and test the full monthly cycle on staging. Verify the new official period covers the legacy monthly closer for the matching governorate/month; no overlapping older periods. Verify the production schema has the competitive period prerequisites before any production port.

The local regression uses disposable PostgreSQL-compatible fixtures to cover preview and snapshot amounts, ten cash entitlements, zero new vouchers, duplicate rejection, budget rejection without writes, and unchanged legacy 5+5 behavior. It does not validate the hosted schema or external payment execution.
