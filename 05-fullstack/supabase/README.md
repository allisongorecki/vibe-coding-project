# Supabase backend: The Retention Engine

The database for the prototype's core data. Tables replace the JSON files in `shared/data/`; the `account_status` view computes the Account tracker's flags.

```
migrations/20261212200000_retention_engine_core.sql   tables, view, access rules
seed.sql                                               the prototype's 7 sample accounts (fictional)
```

## Set it up

**Option A: SQL editor (no install)**

1. Create a project at supabase.com (pick an EU region if your customers are in Europe).
2. Open **SQL Editor** and run the migration file, then `seed.sql`.
3. Check **Table Editor**: 10 tables, 7 accounts.

**Option B: Supabase CLI**

```bash
cd 05-fullstack
supabase link --project-ref <your-project-ref>
supabase db push                                  # runs the migration
psql "<connection string>" -f supabase/seed.sql   # sample data, optional
```

**Then give yourself a login:** in **Authentication → Users**, add your email. Copy the user's ID and run:

```sql
update public.team_members set user_id = '<auth user id>' where display_name = 'You';
```

Until a team member is linked to a login, they can't see any data. "You" is the admin in the sample.

## Tables

| Table | Replaces in the prototype | Written by |
|---|---|---|
| `team_members` | `team.json`, the hard-coded "You" | admins |
| `milestone_definitions` | `baseline.json` → milestones | migration / admins (SQL) |
| `baseline_metrics`, `customer_quotes` | `baseline.json` → metrics, quotes | migration (real research data) |
| `accounts` | `accounts.json` → name, ARR, seats, day, owner | CRM / billing / product sync (service role); team can only change the owner |
| `milestone_confirmations` | `accounts.json` → milestones | team, as themselves, with the customer's agreement |
| `product_signals` | `accounts.json` → detected | product analytics sync; team can dismiss |
| `touchpoints` | `accounts.json` → touchpoints | team (as themselves) and product events; never edited |
| `planned_touchpoints` | `accounts.json` → nextTouchpoint, My week's tasks | team |
| `comments` | `accounts.json` → comments | team, as themselves; only the author edits |

The day count is no longer stored: it is today minus `signed_up_on`.

## The `account_status` view

One row per account with: `day`, `flag` (`no_aha_yet` from day 7, `buyer_only` from day 8, else `on_track`), `followed_up`, `needs_touchpoint`, `days_overdue`, the next touchpoint, and week-three activation (`activation_confirmed` of 3). Same rules as `AccountTracker.dc.html`, kept in one place.

**When a touchpoint is logged**, the app should, in one go: insert into `touchpoints`, set `done_at` on the open planned touchpoint, and plan the next one (for flagged accounts, the day-21 activation check). That is what makes an account show as followed up.

## Not included yet

- **Insights:** the Activation trend and Churn curve still read their illustrative JSON. Once real accounts flow in, they can be computed from `milestone_confirmations` and `accounts.churned_on`.
- **The sync job** that fills `accounts` and `product_signals` from the CRM, billing and product analytics.
- **The prototype is not wired to this database.** The `.dc.html` screens still read JSON; a production front end would query these tables with the Supabase client.
- **Retention rules** for comments (they hold customer details) still need agreeing with legal.

Tested on Postgres 16 with stand-ins for Supabase's auth roles: schema and seed load, and the access rules block anonymous visitors, strangers, editing ARR, confirming as someone else, confirming without the customer's agreement, editing others' comments and self-promotion to admin.
