# Engineering Handoff Note

> Module 4 · Production Specs. Open the black box, make the build legible to an engineer.

**Product:** The Retention Engine · **Last updated:** 12 Dec 2026
**Prototype:** https://claude.ai/artifact/HwmwyYJSzvRXSWL5uaQB1H · **Source browser:** https://claude.ai/artifact/GXo6WDyGc6fsscmHFMm9tM · **Spec:** [PRD.md](PRD.md)

## What this is

The Retention Engine is a clickable prototype of an internal tool for the vendor's enterprise onboarding team: it lists new clients in their first 21 days, flags the ones at risk, lets the team confirm five activation milestones, log touchpoints and comment, and charts activation and churn. It is front end only. Six screens are built as Design canvas components, and they read sample JSON files grouped by feature. There is no backend, no auth and no persistence, so every change is lost on reload. The rules worth keeping (at-risk flag, needs-a-touchpoint, task grouping, week-three activation) are small pure functions and port directly. Everything else needs building: a database for milestones, touchpoints and comments, read integrations with the CRM, billing and product analytics, and the product events that detect the aha action. Only three numbers and two customer quotes are real; all accounts, touchpoints and trend figures are made up.

## Architecture (plain language)

Today it is a front end reading static JSON files; production adds a backend that reads the CRM, billing and product analytics and stores the team's own records.

```
Production, not built yet
  CRM, billing, product analytics ──► API + database (milestones, touchpoints, comments)
                                            ┆ replaces the JSON files
Data today: JSON files, read-only           ▼
  shared/data/   accounts.json · baseline.json · team.json
  insights/data/ cohorts.json · churn.json
                                            │ read when a screen opens
Screens: one component each, by feature     ▼
  overview/Overview   accounts/AccountTracker ⊃ AccountPage   my-week/MyWeek   insights/ActivationTrend · ChurnCurve
```

- **Frontend:** six screens, each one component named after its PRD screen and grouped by feature folder: `overview/`, `accounts/`, `my-week/` and `insights/`. Each component has three parts: the files it loads, its rules as small pure functions, and a display step that turns the result into what the markup shows. The Account tracker is the only component that holds changes; the Account page sits inside it, receives one account, and sends every change back through callbacks.
- **Backend / data:** none yet. Data is sample JSON: `shared/data/accounts.json` (accounts with milestones, product-detected milestones, next touchpoint, touchpoint log and comments), `baseline.json` (real metrics, quotes, hypothesis, milestone definitions, goals), `team.json`, and illustrative `insights/data/cohorts.json` and `churn.json`. Production needs a database for milestones, touchpoints, comments and task owners, plus read access to the CRM (accounts, owners, sign-up dates, churn), billing (ARR) and product analytics (aha detected, seats active, workflow scheduled).
- **Key flows:**
  1. **Load and judge:** a screen opens, fetches its JSON, and runs the rules: at-risk flag (no aha by day 7, or buyer only from day 8), needs a touchpoint (overdue, due within a day, or none scheduled) and next-touchpoint text.
  2. **Confirm a milestone:** on the Account page, a CSM picks a source, adds a note and ticks "the customer agrees". The tracker records who and when, adds a comment, and the activation progress updates.
  3. **Log a touchpoint:** the entry joins the account's history, clears the overdue state, and turns an at-risk flag into Followed up.
  4. **Plan the week:** My week builds its tasks from each account's next touchpoint (overdue, tomorrow, later this week) and its unconfirmed product-detected milestones, grouped by owner.
  5. **Watch the trend:** Activation trend and Churn curve chart precomputed monthly and weekly figures; in production they would be computed from confirmed milestones and churn dates.

## What's solid vs. what's duct tape

Keep the rules, the data shape and the screen split; rebuild everything that stores, fetches or identifies people.

| Area | State | Notes |
|---|---|---|
| Rules as pure functions | solid | At-risk flag, needs-a-touchpoint, next-touchpoint text, task grouping and week-three activation each take one account and return a value. No display code; move them to a shared module and unit-test them. |
| Data shape | solid | An account carries confirmed milestones, product-detected milestones, a next touchpoint, a touchpoint log and comments. Maps directly to tables. |
| Account tracker / Account page split | solid | The tracker owns all data and changes; the page only displays and reports changes through callbacks. |
| Human milestone confirmation | solid | Product signals only mark a milestone "Needs confirming"; a person confirms with a source and the customer's agreement. A product decision, not a shortcut. |
| Data states | solid | Skeleton loading, "No data yet.", "Loading error. Refresh dashboard." and per-column missing-data messages are specified and drawn. |
| Persistence | rough | Confirmations, comments, touchpoints, reassignments and "Mark done" live in component state and vanish on reload. |
| Backend, auth, roles | rough | None. "You" is hard-coded as the current user; owners are role names; anyone could confirm anything. |
| Day counts | rough | Each account's day is a number in the JSON, not worked out from its sign-up date and today. |
| Routing | rough | The Account page is trapped inside the tracker; no deep links, so My week's "Open in tracker" opens the list, not the account. |
| Duplicated rules | rough | My week has its own copy of the at-risk rule; it must move to one shared module. |
| Shared shell | rough | Header, side menu and styles are repeated in every screen (generated by a build script); the Account page uses inline styles. |
| Insights | rough | Activation trend and Churn curve read illustrative figures from JSON, not values computed from accounts. The churn curve's shape is synthetic. |
| Prototype-only controls | rough | The preview data-state switch, the partial-data blanks and the "Retry sync" buttons only change what's shown. |
| Thresholds | rough | Day 7, day 8, the 21-day window and "due within a day" are numbers inside the rules, not settings. |
| Charts | rough | Hand-drawn SVG in markup; the console logs harmless warnings while the chart template loads. |

## Risks & assumptions for the team

The biggest technical risk is that the product events the milestones depend on may not exist; the biggest product risk is that the hypothesis is still untested.

| Risk or assumption | Why it matters | What to do first |
|---|---|---|
| The "aha" action is assumed: a team's first workflow with a step finished by someone other than the buyer | Milestone 2, the flags and week-one activation all hang on it | Agree the definition with product before building detection |
| Product analytics may not emit the events needed (aha detected, seat activated, workflow scheduled) | Without them, every milestone is manual and "Needs confirming" never appears | Audit existing events; add the missing ones to the product |
| Account IDs may not match across the CRM, billing and product analytics | Joining ARR, owner and activity per account fails | Pick one account key and map the others to it |
| The hypothesis is not validated; week-three activation has no baseline | The tool may be built around the wrong lever | Start recording milestone confirmations now to get a baseline |
| About 10 new enterprise accounts a month (from sample data) | Monthly figures swing by about 10 points per account | Show counts next to percentages; judge trends over several months |
| CSMs must confirm milestones by hand | If they don't, activation reads lower than reality | Keep confirming to one click from My week; review usage after a month |
| The tool overlaps the CRM's account view | Two places to log touchpoints means one gets ignored | Decide whether to sync touchpoints both ways or read them from the CRM |
| Comments and notes will hold customer details | Needs access control and retention rules | Limit access to the onboarding team; agree retention with legal |
| The prototype runs only on the Design canvas runtime | Its `.dc.html` template syntax doesn't port; production needs a rebuild in your own stack | Reuse the rules, data shape and layouts, not the files |
| All accounts, touchpoints, comments and trend figures are made up | Screens look more finished than the evidence is | Only 30%, 22%, 1.4, the two quotes and the hypothesis are real |

## How to run it

There is nothing to install: the prototype runs in Claude's Design canvas, and the source can be read in a browser.

```
1. Open the prototype:  https://claude.ai/artifact/HwmwyYJSzvRXSWL5uaQB1H
   Each screen is a frame on the canvas; press Play on a frame, or open it full window.
   Access is owner-only until it is shared from that page.

2. Start at the Account tracker. Click an account name to open its page, switch accounts
   from the dropdown, confirm a milestone, post a comment or log a touchpoint, then go back
   and watch the flag and next touchpoint change.

3. See each data state: the dashed "Prototype · preview data state" bar on the Account
   tracker switches between Live, Partial data, Loading, Empty and Fetch failed.

4. Read the code:  https://claude.ai/artifact/GXo6WDyGc6fsscmHFMm9tM
   Screens:  overview/  accounts/  my-week/  insights/
   Data:     shared/data/  insights/data/

5. Change the data: edit the JSON files and publish them back to the canvas (ask Claude
   in this project to do it). Screens reload their data each time they open.

6. Specs: 04-production/PRD.md in this repo. The repo holds the specs, not the
   prototype's code.

Note: the .dc.html files cannot run on their own; they need the canvas runtime
(support.js). Running it locally means rebuilding the screens in your own front-end stack.
```
