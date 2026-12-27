# PROMPTS.md: Living Prompt Pack

> Module 3 · Prompt Chaining. Re-architect the build with prompt chains; capture the reusable ones here.

## How to use this pack

_Each prompt is a reusable step. Chain them: the output of one becomes the input to the next._

## Prompt chain: [name your flow]

### Step 1: Expand: add the two missing screens
```
Add these two screens. Each fills a gap the current three leave open.

1. Activation trend by sign-up month

The overview sets goals: week-three activation above 80%, seats rising to 3 or more, churn dropping. But nothing shows whether those numbers are moving. Today's tracker only covers the 7 accounts in their first 21 days, and the churn screen is one fixed 90-day curve. This screen would group accounts by the month they signed up and chart, month by month:

Week-three activation against the 80% line. It's also where that missing week-three baseline gets measured.
The aha action by day 7 (week 1 of the three-week path), against today's 22%.
Seats active per account, against 1.4.
90-day churn, against 30%. This only fills in once a group of accounts reaches day 90.

Each month's row would also show which milestone most accounts got stuck on. That tells the team whether to fix week 1 or week 2. Without this screen, nobody can tell whether the guided path is working.

2. My week: the onboarding team's to-do list

The tracker is organised by account, but the team works by task. This screen would list every touchpoint due or overdue across all accounts, grouped into today, this week and overdue. It would also list the milestones waiting for someone to confirm them. Each item would have:

An owner, filling the [onboarding owner] placeholder that's empty today.
A one-click way to log the touchpoint or confirm the milestone.
A link to the account page.

A workload view per team member would show who has too many at-risk accounts. Without this screen, an overdue call like Massive Robotics' 6-day-late check-in only gets noticed if someone happens to open the tracker and filter for it.
```

### Step 2: Behavior: handle loading, empty and error states
```
Apply the following logic constraints to the Account Tracker flow:
- Use skeleton screens for the New enterprise clients in their first 21 days loading state.
- If no data is present, show the empty state: "No data yet.".
- On fetch failure, trigger the error state: "Loading error. Refresh dashboard.".

Maintain the same design language throughout and tether all behavior strictly to these rules.

Add any other constraints specific to each column in this table as you see fit so that the user has a clear call to action how to obtain the missing data.
```

### Step 3: Refine: polish one thing on one screen
```
The Account Tracker needs a professional Confluence-style polish.
1. Start by listing the 3 biggest gaps in typography and spacing compared to Confluence.
2. Once you've identified those, update the  entire table. Also adjust column 4 in the account tracker table to match. Remove naming the details. 

Don't change anything else in the project or touch the underlying logic.
```

## Reusable techniques learned

- Limit what it can change.
- Ask it to update the change on all screens (parts of the prototype).
- One change per request.

## What broke (and the fix)

_Where a single mega-prompt failed and chaining fixed it._

UI fixes, specific changes, edge cases, error states.

## Show & Swap read

_What my partner understood from my prompts with no explanation, and what I'll change._

- **What they said each prompt does:** Done in class as group. 
- **What they'd swap to reuse it:** Done in class as group. 
- **What I'll tighten:** Done in class as group. 
