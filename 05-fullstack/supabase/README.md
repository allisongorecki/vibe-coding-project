# Supabase backend: The Retention Engine

The database for the prototype's core data. Tables replace the JSON files in `shared/data/`; the `account_status` view computes the Account tracker's flags.

```
migrations/20261212200000_retention_engine_core.sql          tables, view, first access rules
migrations/20261219120000_email_auth_user_scoped_access.sql  email sign-up, user_id on every record, per-user access
seed.sql                                                      the prototype's 7 sample accounts (fictional)
../app/                                                       sign-up / login page (index.html, config.example.js)
```

## Set it up

**1. Create the project and run the SQL.** Create a project at supabase.com, open **SQL Editor**, and run in this order:

1. `migrations/20261212200000_retention_engine_core.sql`
2. `seed.sql` (optional: the 7 fictional sample accounts)
3. `migrations/20261219120000_email_auth_user_scoped_access.sql`

With the CLI instead: `supabase link --project-ref <ref>`, `supabase db push`, then run `seed.sql` with `psql`. With the CLI, the seed runs after both migrations; that works too.

**2. Turn on email sign-up.** In **Authentication → Sign In / Providers → Email**: Email provider on, "Confirm email" on. In **Authentication → URL Configuration**: set Site URL to where the app is hosted and add it to Redirect URLs (for local testing, `http://localhost:8000`).

**3. Run the sign-up page.** Copy `app/config.example.js` to `app/config.js`, fill in your Project URL and anon key (Project Settings → API), then serve the folder:

```bash
cd 05-fullstack/app && python3 -m http.server 8000
```

Open http://localhost:8000, sign up, and confirm your email. Every sign-up becomes a team member with role `csm`.

**4. Give yourself accounts.** New users see no accounts until one is assigned to them. To take the sample accounts, run in the SQL Editor:

```sql
update public.accounts
   set owner_id = (select id from public.team_members where email = 'you@yourcompany.com')
 where owner_id = (select id from public.team_members where display_name = 'You');
```

To make someone an admin: `update public.team_members set role = 'admin' where email = '...';`

## Tables

| Table | Replaces in the prototype | Written by |
|---|---|---|
| `team_members` | `team.json`, the hard-coded "You" | admins |
| `milestone_definitions` | `baseline.json` → milestones | migration / admins (SQL) |
| `baseline_metrics`, `customer_quotes` | `baseline.json` → metrics, quotes | migration (real research data) |
| `accounts` | `accounts.json` → name, ARR, seats, day, owner | CRM / billing / product sync (service role); owners hand off with `reassign_account()` |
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

## Access: you see only your own records

Every account-linked row (`accounts`, `milestone_confirmations`, `product_signals`, `touchpoints`, `planned_touchpoints`, `comments`) has a `user_id`: the login of the account's owner. Row level security shows a row only when `user_id = auth.uid()`.

- **Set by the database, not the app.** Triggers copy `user_id` from the account's owner on every insert, so a forged `user_id` from the browser is overwritten.
- **It follows the account.** When an owner hands an account to a colleague with `reassign_account(account_id, new_owner_id)`, the account and all its records move to them, and the previous owner no longer sees them.
- **Sign-up links existing members.** If an admin created a team member with an email beforehand, signing up with that email links to that member and their accounts. Otherwise a new member is created as `csm`; the role is never taken from sign-up data.
- **Shared reference data:** milestone definitions, baseline metrics and quotes are readable by any signed-in user.
- **Colleagues:** `list_teammates()` returns names and roles only, so you can pick who to hand an account to.
- **Anonymous visitors:** nothing.

Tested on Postgres 16 with stand-ins for Supabase Auth. Two sign-ups each saw only their own accounts and records. A forged `user_id` was overwritten. Commenting on, or taking, someone else's account was refused. A hand-off moved the account with its 2 comments and 6 touchpoints. Signing up with an email that was set up beforehand linked to that member's accounts. Promoting yourself to admin was refused.
