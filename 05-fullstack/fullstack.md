# Full-Stack: Data, Access Rules, Edge Cases, Deploy

> Module 5 · Full-Stack. Add data schemas, access rules, and edge cases; stress-test and deploy.

## Deployed link

_The working, shareable link that survives real users._

_____

## Data schema

Supabase (Postgres). Migration, seed and setup steps: [supabase/](supabase/README.md).

| Entity | Key fields | Notes |
|---|---|---|
| `team_members` | id, user_id → auth.users, email, display_name, role (csm, onboarding_lead, solutions_engineer, admin), active | Replaces team.json and the hard-coded "You" |
| `accounts` | id ('ACC-1447'), crm_id, billing_id, product_id, name, signed_up_on, arr, seats_active, path_week, owner_id, user_id, churned_on | Written by the CRM/billing/product sync; day = today − signed_up_on |
| `milestone_definitions` | id (m1–m5), position, title, due_day, counts_for_activation | m2–m4 count toward week-three activation |
| `milestone_confirmations` | account_id, milestone_id, reached_on, source, customer_agrees, note, confirmed_by, confirmed_at | One per account and milestone; a person and the customer's agreement required (except m1) |
| `product_signals` | account_id, milestone_id, detected_on, note, status (open, confirmed, dismissed) | "Needs confirming"; closes automatically on confirmation |
| `touchpoints` | account_id, occurred_on, type, summary, outcome, logged_by | Append-only log |
| `planned_touchpoints` | account_id, due_on, type, title, owner_id, done_at, done_by | One open per account; drives My week |
| `comments` | account_id, milestone_id (null = general), author_id, body, created_at | 1–2,000 characters |
| `baseline_metrics`, `customer_quotes` | id, label/value · body, speaker, churn_day | The real research data |
| `account_status` (view) | day, flag, followed_up, needs_touchpoint, days_overdue, activation_confirmed | The tracker's rules, in one place |

## Access rules

_Who can see / do what? Where are the auth boundaries?_

Email and password sign-up and login through Supabase Auth, with email confirmation. Page: [app/](app/index.html). Row level security is on for every table.

- **You see only records where `user_id` matches your session.** Every account and account-linked record (confirmations, product signals, touchpoints, planned touchpoints, comments) has a `user_id` = the login of the account's owner, set by database triggers, never by the browser.
- **Anonymous visitors:** nothing.
- **Signed-in users:** read and write only on their own accounts; confirm, log and comment only as themselves; edit or delete only their own comments; see only their own team member row and may change only their display name.
- **Hand-off:** `reassign_account()` moves an account and all its records to a colleague; the previous owner loses access.
- **Reference data** (milestone definitions, baseline metrics, quotes): readable by any signed-in user.
- **Roles:** every sign-up is a `csm`; admins are set in the database only. Admins may undo a confirmation on their own accounts.
- **Sync job (service role, server-side only):** writes account details and product signals. The service key never goes to the browser.

## Edge cases hardened

| Case | Before | After |
|---|---|---|
| Empty / first-run state | _____ | _____ |
| Bad / malicious input | _____ | _____ |
| Failure / offline | _____ | _____ |

## Stress test results

_What you threw at it, and what held / broke._

_____
