# Full-Stack: Data, Access Rules, Edge Cases, Deploy

> Module 5 · Full-Stack. Add data schemas, access rules, and edge cases; stress-test and deploy.

## Deployed link

_The working, shareable link that survives real users._

https://claude.ai/artifact/BZA5XrkdK3frWnpPrtkrzo

**Public demo (GitHub Pages):** https://allisongorecki.github.io/vibe-coding-project/ — the same app with sign-in and all six screens, saving data in each visitor's browser only. Source: [docs/index.html](../docs/index.html).

**Full version (Claude):** The Retention Engine runs as a Claude artifact with a hosted database. It opens on an email and password sign-in page, then shows all six screens: Overview, Account tracker, Account page, My week, Activation trend and Churn curve. The link is private to the owner until it is shared from its Share menu; teammates need **Contributor** access to save their own data. Page source: [live-app/index.html](live-app/index.html).

## Data schema

Hosted document database (one per artifact). Each user's records live in a private area keyed to their `user_id`.

| Entity | Key fields | Notes |
|---|---|---|
| Account | id, user_id, name, segment, signedUpOn, arr, seats, milestones (m1–m5), detected, nextTouchpoint, touchpointsById, commentsById, doneTasks, followUpDay, updatedAt, updatedBy | One document per enterprise account at `data/users/{user_id}/lists/accounts/{id}`. The day count is worked out from `signedUpOn`, not stored. Comments, touchpoints, milestones and done tasks are stored by their own ID, so simultaneous edits merge; the same field edited twice: last write wins. |
| User profile (sign-in) | user_id, email, salt, hash, createdAt, updatedAt | One per user at `data/users/{user_id}/profile`. The password is never stored, only a salted PBKDF2 hash (SHA-256, 210,000 rounds). |
| Visit (analytics) | analytics/{user_id} → sessions{id: start, last, views, screens{name: count}, first} | One record per person, holding their visits (newest 300). Written only by that person; read only by the owner on the Analytics page: visitors, page views, views per visit, duration, bounce rate. |
| Reference data | `reference/milestones`, `reference/baseline`, `reference/cohorts`, `reference/churn`, `reference/samples` | Shared and read-only: milestone definitions, the real research numbers (30%, 22%, 1.4) and quotes, illustrative monthly history, the churn curve, and the 7 sample accounts. |

**Production path:** a Postgres version of the same model, with row level security and Supabase email login, is written and tested locally in [supabase/](supabase/README.md) and [app/](app/index.html). It needs a Supabase project to run.

## Access rules

_Who can see / do what? Where are the auth boundaries?_

- **Two sign-ins.** Users must be signed in to claude.ai, which gives the platform their user ID. The app then asks for its own email and password.
- **Only your own records.** Each user's accounts and profile live in a private area keyed to their `user_id`, and every record also carries that `user_id`. The page only reads records where `user_id` matches the session. Nobody else can read or write them, including the artifact owner.
- **Reference data:** anyone with access can read it; only the owner can change it.
- **Analytics:** each visitor writes only their own visit record; only the owner can read them all. The sign-in page tells people visits are counted.
- **Saving needs Contributor access.** Viewers can open the page but can't write anything.
- **Sign-in protection:** five wrong passwords lock sign-in for 30 seconds. Sessions end when the tab closes or on Sign out.
- **Limits:** emails are not verified, because the app cannot send email. A password reset needs the matching email, since the claude.ai sign-in already proves who the user is.

## Edge cases hardened

| Case | Before | After |
|---|---|---|
| Empty / first-run state | "No data yet." with no next step; sample data hard-coded into the page. | Skeleton placeholders while loading. With no accounts: "Track your first enterprise account" with a **Get started** button (add-account form) or load sample data. My week shows "You're all caught up" when nothing is due. |
| Bad / malicious input | Changes lived only in page memory; no sign-in, length limits, or date and number checks. | Inline checks: company name required, sign-up date not in the future, ARR zero or more, whole seats, milestone day 0 to today, customer-agreement tick required. Comments capped at 2,000 characters, touchpoints at 500. All stored text shown as plain text, so `<script>` can't run. Passwords hashed; repeated wrong guesses locked out. |
| Failure / offline | "Loading error. Refresh dashboard."; edits lost on reload. | Inline error with **Retry** for failed loads and failed saves; a retried save re-sends the same change, so nothing is duplicated. A "taking longer than usual" notice after 10 seconds. Data saved on the server; simultaneous edits merge, last write wins on the same field. |

## Stress test results

_What you threw at it, and what held / broke._

Tested on 19 Dec 2026, in a local browser against a stand-in database that merges saves like the real one and can be made to fail or slow down, plus access checks on the live database.

| Test | Result |
|---|---|
| 37 accounts (7 sample + 30 test) | Held: 4 pages of 10; sorting on all six columns; sort returns to page 1; last page shows 31–37. |
| 12 touchpoints on one account | Held: 5 per page with Previous / Next. |
| Accounts fail to load, then Retry | Held: inline error, Retry loads all rows. |
| Reference data fails to load | Held: inline error with Retry on that screen only. |
| Load never answers | Held: skeleton, then "taking longer than usual" with Retry after 10 seconds. |
| Save fails, then Retry | Held: inline "Couldn't save", Retry saved the comment once. |
| Two tabs edit the same account at once | Held: both new comments kept; next touchpoint took the later save; the other tab saw a "changed elsewhere" note. |
| Empty account, then Get started | Held: form rejected a missing name; account created and opened. |
| Wrong password, too-short password | Held: clear errors; the stored record has no plain-text password. |
| Live database: Contributor edits reference data | Refused. |
| Live database: Contributor writes into another user's space | Refused. |
| Live database: Contributor writes to own space | Allowed. |

Not yet tested: the signed-in app on the live link with more than one real person, and load from many simultaneous users.
