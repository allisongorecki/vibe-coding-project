# Living PRD

> Module 4 · Production Specs. Refactor for readability; extract a living PRD that stays true as the build evolves.

**Product:** The Retention Engine · **Scenario:** B2B SaaS, value risk · **Last updated:** 12 Dec 2026 (after the feature-folder refactor)
**Prototype:** https://claude.ai/artifact/HwmwyYJSzvRXSWL5uaQB1H

## Problem

Too many new enterprise accounts leave before day 90. 30% are gone within 3 months, only 22% reach the "aha" action in week one, and adoption rarely spreads past the buyer.

| Metric | Today | What it means |
|---|---|---|
| 90-day churn | 30% | Share of new accounts gone within 3 months |
| Activation rate | 22% | Reach the "aha" action in week one |
| Seats active / account | 1.4 | Adoption rarely spreads past the buyer |

Churned customers describe two failures: never seeing the value, and never getting the team on board.

- "I signed up, poked around for ten minutes, and never figured out what it actually did for my team." Ops lead, churned day 12
- "Nobody on my team adopted it, so I stopped logging in. It felt like one more tool to babysit." Eng manager, churned day 47

The Retention Engine exists to act on this hypothesis:

> We believe a guided three-week activation path that surfaces the core "aha" action will cause more new accounts reaching first value and staying past 90 days for new B2B SaaS accounts. We'll know we're right when week-three activation rises above 80% and 90-day churn drops.

**The hypothesis is not validated yet.** The three metrics and two quotes above are the only real evidence, and they show the problem, not the fix. Week-three activation has no baseline: today's 22% is a week-one figure. The prototype's trend screen shows activation rising after September, but those figures are made up and must not be cited as a result.

The product's job is therefore twofold: give the onboarding team one place to move each new client through the three-week milestones, and record those milestones so the hypothesis can finally be tested.

## Users & jobs

- **Primary user:** the vendor's enterprise onboarding team, chiefly the customer success manager (CSM) who owns a new client's first 90 days. The onboarding lead and solutions engineers work in the same accounts. End customers never see this tool.
- **Job to be done:** when a new enterprise client signs up, I want to see where they stand on the three-week path and what I should do next, so I can get their team to first value before day 21 and keep them past day 90.

| User | What they do in the tool | Prototype screen |
|---|---|---|
| CSM | Works through overdue and upcoming touchpoints, logs calls and emails, confirms milestones with the customer | My week, account page |
| Onboarding lead | Spots at-risk accounts, rebalances work between team members, comments on accounts | Account tracker, My week (team workload) |
| Solutions engineer | Records what they saw while setting up a client's first workflow | Account page (comments) |
| Retention or CS leader (secondary) | Checks whether activation and churn are moving month by month | Overview, Activation trend, Churn curve |

The roles come from the prototype's sample comments and task owners. They have not been checked against the real team's structure.

## Scope

- **In:**
  - **Overview:** baseline metrics, customer quotes, the hypothesis, the milestones and the goals.
  - **Account tracker:** every new client in its first 21 days, with stage, milestones, next touchpoint and an at-risk flag. Filters for needs a touchpoint, at risk, on track and missing data.
  - **Account page:** five milestones with confirmation, team comments, touchpoint history and logging, and a switch-account dropdown.
  - **My week:** touchpoints due or overdue across all accounts, milestones waiting for confirmation, task owners and team workload.
  - **Activation trend:** week-one and week-three activation, seats per account and 90-day churn by sign-up month.
  - **Churn curve:** share of new accounts still active over 90 days, and losses by week.
  - **Data states:** loading, empty, error and missing-field handling in the tracker.
- **Out (explicitly):**
  - Anything the end customer sees, including the in-product guided path itself. An early version of the prototype showed it and was removed.
  - A/B testing, control groups and experiment readouts. These were also removed from the prototype.
  - Sending emails or in-app prompts from the tool. It records touchpoints; it doesn't deliver them.
  - Accounts past day 90, renewals and expansion.
  - Building integrations beyond reading from the CRM, billing and product analytics (see Data & events).
  - Permissions, notifications and mobile layouts. The prototype doesn't cover them.

## Requirements

Sixteen requirements, ten of them Must. The prototype shows how each one should behave, but none is built against real data yet.

| # | Requirement | Priority | Acceptance criteria |
|---|---|---|---|
| 1 | Account tracker lists every new enterprise client in its first 21 days | Must | Shows each account whose CRM sign-up date is 0–21 days ago, with account, day, ARR, stage, milestones confirmed (x of 5), next touchpoint and flag. Day and ARR are right-aligned. |
| 2 | At-risk flag per account | Must | No aha yet: milestone 2 not confirmed or spotted by day 7. Buyer only: aha reached but 1 seat active from day 8. Otherwise On track. Followed up once a touchpoint is logged on a flagged account. |
| 3 | Needs-a-touchpoint rule | Must | An account counts when its next touchpoint is overdue, due within 1 day, or none is scheduled. Overdue shows in red with the number of days overdue. |
| 4 | Milestones are confirmed by a person, not by product data alone | Must | Milestones 2–5 need a source (seen in product, call or email) and a ticked "customer agrees". The record keeps who confirmed it and on which day, and adds a comment to the account. |
| 5 | Product-detected milestones wait for confirmation | Must | When product data shows a milestone, it reads "Needs confirming" with the evidence, and is never confirmed automatically. |
| 6 | Week-three activation is calculated from milestones | Must | An account is activated when milestones 2–4 are confirmed by day 21. Reported per sign-up month, with months not yet at day 21 marked partial. |
| 7 | Log a touchpoint on an account | Must | Type (CSM call, email, in-app prompt), outcome and note. It appears in the account's history with its day and clears the overdue state. |
| 8 | Team comments on an account | Should | Comment linked to a milestone or General, shown newest first with author role and day. |
| 9 | Account page opens from the tracker and switches accounts | Must | Clicking an account opens its page. A dropdown switches to any other account in the list. Returning to the tracker keeps the filter. |
| 10 | Changes are saved and shared | Must | Confirmations, comments, touchpoints and reassignments persist after reload and are visible to the whole team. |
| 11 | Loading, empty and error states | Must | Skeleton rows while loading. "No data yet." when there are no accounts. "Loading error. Refresh dashboard." with a refresh button when the fetch fails. |
| 12 | Missing fields say where the data comes from | Should | A missing field shows "—", its source (CRM, billing or product) and a retry. A missing stage sets the flag to No data. A missing next touchpoint shows "None scheduled" and a way to schedule one. |
| 13 | My week task list | Should | Groups tasks into overdue, due tomorrow, later this week and milestones to confirm. Everyone / Only mine switch, Mark done with undo, owner reassignment, and a link that opens that account's page. |
| 14 | Activation trend by sign-up month | Should | Week-one and week-three activation, seats per account and 90-day churn per month, with goal lines at 80% and 2 seats. Partial months marked. |
| 15 | Team workload | Could | Per owner: accounts owned, at-risk accounts, open tasks and overdue tasks. Updates when work is reassigned or done. |
| 16 | Churn curve from real churn dates | Could | Share of new accounts still active from day 0 to 90, and losses per week, computed from actual churn dates. |

In the prototype, nothing is saved: confirmations, comments, touchpoints and reassignments disappear on reload. Screens load their data from JSON files, so the loading and error states are real; the empty and partial-data states are shown through a preview switch. My week can only open the tracker list, not a specific account page.

## Data & events

The product reads accounts from three systems and writes its own milestone, touchpoint and comment records. In the prototype, all of this is sample data in JSON files, grouped by feature; the screens load them when they open and never write back.

**Data**

| Entity | Key fields | Source in production | In the prototype | Prototype file |
|---|---|---|---|---|
| Account | ID, name, segment, sign-up date, owner | CRM | 7 fictional accounts from the churn dashboard's generated sample | `shared/data/accounts.json` |
| ARR | Annual contract value | Billing | Sample values | `shared/data/accounts.json` |
| Product activity | Workflow created, step handed off, step completed by a teammate, seats active, schedule set | Product analytics | Made up per account | `shared/data/accounts.json` |
| Milestone | Account, milestone 1–5, state, confirmed by, day, source | This tool | Made up; new confirmations lost on reload | `shared/data/accounts.json`, definitions in `shared/data/baseline.json` |
| Touchpoint | Account, day, type, outcome, note, due day, owner | This tool, plus email and calendar logs if connected | Made up; new ones lost on reload | `shared/data/accounts.json` |
| Comment | Account, author, day, linked milestone, text | This tool | Made up; new ones lost on reload | `shared/data/accounts.json` |
| Team | Members who can own accounts and tasks | Directory or CRM users | Role names, not people | `shared/data/team.json` |
| Baseline | 90-day churn, activation rate, seats per account, quotes, hypothesis, goals | Analytics and research | Given by the project owner (real) | `shared/data/baseline.json` |
| Monthly cohorts | Accounts, week-one and week-three activation, seats, churn per sign-up month | Computed from the above | Illustrative | `insights/data/cohorts.json` |
| Churn | Account, churn date, reason | CRM or billing | Only the 30% total is real; the curve's shape comes from the generated sample | `insights/data/churn.json` |

**Events**

| Event | Fired when | Used for |
|---|---|---|
| `account_signed_up` | An account is created in the CRM | Day count, tracker list |
| `path_step_shown` | The in-product path shows a week's step | Touchpoint history |
| `aha_detected` | A workflow step is completed by someone other than the buyer | Milestone 2 "Needs confirming" |
| `seat_activated` | A new person uses the workflow | Seats active, milestone 3, Buyer only flag |
| `workflow_scheduled` | The workflow is set to run on a schedule | Milestone 4 "Needs confirming" |
| `milestone_confirmed` | A team member confirms a milestone | Week-three activation, audit trail |
| `touchpoint_logged` | A team member logs a call, email or prompt | Overdue state, flags, workload |
| `task_reassigned` / `task_done` | A task changes owner or is completed | My week, team workload |
| `account_churned` | An account cancels or doesn't renew | 90-day churn, churn curve |

The event names are proposals. None of these events exists in the prototype, and none has been checked against what the product or CRM records today.

**Prototype structure**

Each screen is one component named after its screen, grouped by feature. Data lives only in the JSON files; the rules (at-risk flag, needs a touchpoint, next-touchpoint text, task grouping) are small named functions in each component; the rest of each component only formats what the rules return.

```
project/
├── overview/Overview.dc.html
├── accounts/
│   ├── AccountTracker.dc.html   loads accounts, applies the rules, holds every change
│   └── AccountPage.dc.html      display only; shown inside the Account tracker
├── my-week/MyWeek.dc.html       tasks worked out from the shared account data
├── insights/
│   ├── ActivationTrend.dc.html
│   ├── ChurnCurve.dc.html
│   └── data/  cohorts.json · churn.json
└── shared/data/  accounts.json · baseline.json · team.json
```

| Screen | Component | Reads |
|---|---|---|
| Overview | `overview/Overview.dc.html` | `shared/data/baseline.json` |
| Account tracker | `accounts/AccountTracker.dc.html` | `shared/data/accounts.json`, `shared/data/baseline.json` |
| Account page | `accounts/AccountPage.dc.html` | Nothing directly: one account passed in by the Account tracker |
| My week | `my-week/MyWeek.dc.html` | `shared/data/accounts.json`, `shared/data/team.json` |
| Activation trend | `insights/ActivationTrend.dc.html` | `insights/data/cohorts.json`, `shared/data/baseline.json` |
| Churn curve | `insights/ChurnCurve.dc.html` | `insights/data/churn.json`, `shared/data/baseline.json` |

The Account page sits inside the Account tracker because separate screens in the prototype can't pass along which account was picked.

**What is real and what is mocked**

| Real (given by the project owner) | Mocked |
|---|---|
| 30% 90-day churn, 22% week-one activation, 1.4 seats per account | All 7 accounts, their names, IDs, days and ARR |
| Both customer quotes | Every touchpoint, milestone state, comment and task owner |
| The hypothesis and its 80% target | Every monthly figure on the activation trend, and the guided path's September start |
| | The churn curve's shape and its monthly and weekly figures |
| | The empty and partial-data states, shown through a preview switch |

## Open questions

The biggest unknown is whether the hypothesis holds at all: nothing so far measures week-three activation or links the path to churn.

- [ ] **What is the real aha action?** The prototype assumes a team's first workflow with a step finished by someone other than the buyer.
- [ ] **What is today's week-three activation?** The 80% target has no baseline; 22% is a week-one figure.
- [ ] **How will we know the path caused any change?** Experiment framing was removed from the tool, so a before/after comparison needs a decision on method and owner.
- [ ] **How many new enterprise accounts arrive each month?** At about 10 a month, one account moves a monthly figure by roughly 10 points.
- [ ] **Which product events exist today?** Aha detection, seats active and scheduling all depend on product analytics we haven't confirmed.
- [ ] **Who owns each account, and who can confirm milestones?** Owners are placeholders in the prototype.
- [ ] **Do touchpoints come from email and calendar automatically, or are they logged by hand?**
- [ ] **Where do churn dates and reasons live: CRM, billing or both?**
- [ ] **Does the tool replace or sit beside the CRM's own account view?**
