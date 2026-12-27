-- Sample data from the prototype (fictional accounts). Dates are relative to the day you run it.
-- Team members have no login yet: link each to a Supabase Auth user (see README).

insert into public.team_members (display_name, role) values
  ('You', 'admin'),
  ('CSM 2', 'csm'),
  ('Onboarding lead', 'onboarding_lead'),
  ('Solutions engineer', 'solutions_engineer');

insert into public.milestone_definitions (id, position, title, detail, due_label, due_day, why, in_overview, counts_for_activation) values
  ('m1', 1, 'Workspace set up', 'Account created and the guided path started.', 'Day 0', 0, null, false, false),
  ('m2', 2, 'Aha action reached', 'The team''s first workflow, with a step finished by someone other than the buyer.', 'Week 1', 7, '“never figured out what it actually did for my team”', true, true),
  ('m3', 3, 'Three people active', 'Adoption spreads past the buyer.', 'Week 2', 14, '“Nobody on my team adopted it” and 1.4 seats per account', true, true),
  ('m4', 4, 'Workflow runs on a schedule', 'It runs every week without the buyer starting it.', 'Week 3', 21, '“one more tool to babysit”', true, true),
  ('m5', 5, 'Day-90 review held', 'A review call with the customer before day 90.', 'Day 90', 90, 'Most churn lands in the last month', true, false);

insert into public.baseline_metrics (id, label, value, note, tone) values
  ('churn90', '90-day churn', '30%', 'Share of new accounts gone within 3 months.', 'bad'),
  ('activation', 'Aha action by day 7', '22%', 'Week 1 of the three-week activation path.', 'warn'),
  ('seats', 'Seats active / account', '1.4', 'Adoption rarely spreads past the buyer.', 'warn');

insert into public.customer_quotes (id, body, speaker, churn_day) values
  ('q1', 'I signed up, poked around for ten minutes, and never figured out what it actually did for my team.', 'Ops lead', 12),
  ('q2', 'Nobody on my team adopted it, so I stopped logging in. It felt like one more tool to babysit.', 'Eng manager', 47);

insert into public.accounts (id, name, segment, signed_up_on, arr, seats_active, path_week, owner_id) values
  ('ACC-1447', 'Initech Foods', 'Enterprise', current_date - 16, 311000, 4, 3, (select id from public.team_members where display_name = 'You')),
  ('ACC-1275', 'Pied Media', 'Enterprise', current_date - 15, 234000, 2, 2, (select id from public.team_members where display_name = 'CSM 2')),
  ('ACC-1593', 'Oceanic Bio', 'Enterprise', current_date - 14, 139000, 1, 2, (select id from public.team_members where display_name = 'You')),
  ('ACC-1325', 'Monarch Systems', 'Enterprise', current_date - 13, 103000, 1, 1, (select id from public.team_members where display_name = 'CSM 2')),
  ('ACC-1122', 'Massive Robotics', 'Enterprise', current_date - 13, 262000, 1, 1, (select id from public.team_members where display_name = 'You')),
  ('ACC-1330', 'Monarch Studios', 'Enterprise', current_date - 6, 220000, 1, 1, (select id from public.team_members where display_name = 'Onboarding lead')),
  ('ACC-1080', 'Umbrella Studios', 'Enterprise', current_date - 3, 179000, 1, 1, (select id from public.team_members where display_name = 'Onboarding lead'));

insert into public.milestone_confirmations (account_id, milestone_id, reached_on, source, customer_agrees, confirmed_by) values
  ('ACC-1447', 'm1', current_date - 16 + 0, 'product', false, null),
  ('ACC-1447', 'm2', current_date - 16 + 5, 'product', true, (select id from public.team_members where display_name = 'You')),
  ('ACC-1447', 'm3', current_date - 16 + 9, 'product', true, (select id from public.team_members where display_name = 'You')),
  ('ACC-1447', 'm4', current_date - 16 + 15, 'call', true, (select id from public.team_members where display_name = 'Onboarding lead')),
  ('ACC-1275', 'm1', current_date - 15 + 0, 'product', false, null),
  ('ACC-1275', 'm2', current_date - 15 + 10, 'call', true, (select id from public.team_members where display_name = 'CSM 2')),
  ('ACC-1593', 'm1', current_date - 14 + 0, 'product', false, null),
  ('ACC-1325', 'm1', current_date - 13 + 0, 'product', false, null),
  ('ACC-1122', 'm1', current_date - 13 + 0, 'product', false, null),
  ('ACC-1330', 'm1', current_date - 6 + 0, 'product', false, null),
  ('ACC-1080', 'm1', current_date - 3 + 0, 'product', false, null);

insert into public.product_signals (account_id, milestone_id, detected_on, note) values
  ('ACC-1593', 'm2', current_date - 14 + 3, 'Spotted in the product on day 3, but the teammate never accepted the step. Confirm only if the team is really using it.'),
  ('ACC-1330', 'm2', current_date - 6 + 2, 'Spotted in the product on day 2: a teammate finished step 1. Confirm with the customer.');

insert into public.touchpoints (account_id, occurred_on, type, summary, outcome, logged_by) values
  ('ACC-1447', current_date - 16 + 0, 'Product event', 'Signed up; guided path started', 'Week 1 step shown', null),
  ('ACC-1447', current_date - 16 + 4, 'Product event', 'Aha action: first workflow handed to a teammate', 'Spotted in product', null),
  ('ACC-1447', current_date - 16 + 9, 'Product event', '3 teammates joined the workflow', 'Spotted in product', null),
  ('ACC-1447', current_date - 16 + 12, 'CSM call', 'Kick-off with two team leads', 'Completed', (select id from public.team_members where display_name = 'You')),
  ('ACC-1447', current_date - 16 + 15, 'Product event', 'Workflow put on a weekly schedule', 'Spotted in product', null),
  ('ACC-1275', current_date - 15 + 0, 'Product event', 'Signed up; guided path started', 'Week 1 step shown', null),
  ('ACC-1275', current_date - 15 + 9, 'Product event', 'Aha action reached', 'Spotted in product', null),
  ('ACC-1275', current_date - 15 + 11, 'CSM call', 'Check-in with the buyer and one teammate', 'Completed', (select id from public.team_members where display_name = 'CSM 2')),
  ('ACC-1593', current_date - 14 + 0, 'Product event', 'Signed up; guided path started', 'Week 1 step shown', null),
  ('ACC-1593', current_date - 14 + 3, 'Product event', 'Aha action reached', 'Teammate never accepted the step', null),
  ('ACC-1593', current_date - 14 + 8, 'Email', 'Week 2: bring three people in', 'Opened, no invites sent', (select id from public.team_members where display_name = 'You')),
  ('ACC-1593', current_date - 14 + 10, 'In-app prompt', 'Invite teammates to the workflow', 'Dismissed', null),
  ('ACC-1325', current_date - 13 + 0, 'Product event', 'Signed up; guided path started', 'Week 1 step shown', null),
  ('ACC-1325', current_date - 13 + 2, 'Email', 'Your first workflow in 10 minutes', 'Not opened', (select id from public.team_members where display_name = 'CSM 2')),
  ('ACC-1325', current_date - 13 + 5, 'In-app prompt', 'Reminder: first workflow', 'Dismissed', null),
  ('ACC-1122', current_date - 13 + 0, 'Product event', 'Signed up; guided path started', 'Week 1 step shown', null),
  ('ACC-1122', current_date - 13 + 1, 'In-app prompt', 'Turn one team task into a workflow', 'Dismissed', null),
  ('ACC-1122', current_date - 13 + 3, 'Email', 'Your first workflow in 10 minutes', 'Not opened', (select id from public.team_members where display_name = 'You')),
  ('ACC-1122', current_date - 13 + 6, 'In-app prompt', 'Reminder: first workflow', 'Dismissed', null),
  ('ACC-1330', current_date - 6 + 0, 'Product event', 'Signed up; guided path started', 'Week 1 step shown', null),
  ('ACC-1330', current_date - 6 + 2, 'Product event', 'Aha action reached', 'Spotted in product', null),
  ('ACC-1080', current_date - 3 + 0, 'Product event', 'Signed up; guided path started', 'Week 1 step shown', null),
  ('ACC-1080', current_date - 3 + 1, 'In-app prompt', 'Turn one team task into a workflow', 'Started, not finished', null);

insert into public.planned_touchpoints (account_id, due_on, type, title, detail) values
  ('ACC-1447', current_date - 16 + 21, 'Check', 'Activation check', 'Day-21 activation check: milestones 2 to 4 are already confirmed.'),
  ('ACC-1275', current_date - 15 + 17, 'Email', 'Email: add a third person', 'Invite the third person the buyer named from finance.'),
  ('ACC-1593', current_date - 14 + 15, 'CSM call', 'CSM call to bring the team in', 'Ask which two people should run the workflow with the buyer, and invite them together.'),
  ('ACC-1325', current_date - 13 + 8, 'CSM call', 'CSM call', 'First workflow still not started. Book a call with the buyer.'),
  ('ACC-1122', current_date - 13 + 7, 'CSM call', 'CSM call', 'Walk the buyer through their first workflow live. Prompts and emails were ignored.'),
  ('ACC-1330', current_date - 6 + 8, 'Email', 'Week 2 email: bring three people in', 'Week 2 email: bring three people into the workflow.'),
  ('ACC-1080', current_date - 3 + 4, 'Email', 'Email if the first workflow isn''t finished', 'Send the “first workflow in 10 minutes” email if week 1 isn''t finished.');

insert into public.comments (account_id, milestone_id, author_id, body, created_at) values
  ('ACC-1447', 'm4', (select id from public.team_members where display_name = 'Onboarding lead'), 'Customer confirmed on the call that the workflow now runs every Monday without the buyer.', (current_date - 16 + 15)::timestamptz + interval '10 hours'),
  ('ACC-1447', null, (select id from public.team_members where display_name = 'You'), 'Kick-off went well; two team leads joined and both own a step.', (current_date - 16 + 12)::timestamptz + interval '10 hours'),
  ('ACC-1275', 'm3', (select id from public.team_members where display_name = 'CSM 2'), 'Two people use it now. Buyer named a third person from finance; invite goes out on day 17.', (current_date - 15 + 11)::timestamptz + interval '10 hours'),
  ('ACC-1593', 'm3', (select id from public.team_members where display_name = 'Onboarding lead'), 'Buyer dismissed the in-app prompt to invite teammates. Booking a call for day 15 to find out which two people should run the workflow with them.', (current_date - 14 + 10)::timestamptz + interval '10 hours'),
  ('ACC-1593', 'm2', (select id from public.team_members where display_name = 'You'), 'Teammate still hasn''t accepted step 1. Sent the week 2 email; it was opened, no invites yet.', (current_date - 14 + 8)::timestamptz + interval '10 hours'),
  ('ACC-1593', 'm2', (select id from public.team_members where display_name = 'Solutions engineer'), 'Buyer built the first workflow and handed step 1 to a colleague. Holding off on confirming until that colleague acts on it.', (current_date - 14 + 3)::timestamptz + interval '10 hours'),
  ('ACC-1122', 'm2', (select id from public.team_members where display_name = 'Onboarding lead'), 'No response to the prompts or the email. Need a CSM call to walk the buyer through a first workflow live.', (current_date - 13 + 6)::timestamptz + interval '10 hours');
