# Project: Construction PM App

A simple project management web app for a small construction business (flooring/tile installer). General project managers use this to track customers, sales leads, quotes, active jobs, and billing.

## Stack notes

Rails 8 + PostgreSQL + Turbo/Stimulus; the Gemfile has the rest. What the Gemfile doesn't show:

- **No Node/npm anywhere.** Tailwind CSS v4 runs through `tailwindcss-rails`'s standalone CLI
  (CSS-first config). **daisyUI is vendored** as standalone `.mjs` files
  (`app/assets/tailwind/daisyui.mjs`, `daisyui-theme.mjs`), not an npm package.
- Design-system rules live in `app/views/CLAUDE.md`; testing details in `spec/CLAUDE.md`.
- **`DESIGN.md`** (repo root) is the canonical visual spec (tokens, components, named rules), with
  a `.impeccable/design.json` sidecar; **`PRODUCT.md`** holds users, purpose, and product
  principles. Both are read by the Impeccable design skill (`/impeccable`).

## Testing

**All new test files go in `spec/` (RSpec), never `test/` (Minitest), unless explicitly stated
otherwise.** `bundle exec rspec` runs RSpec; `bin/rails test` still runs the old Minitest suite,
which is kept passing but gets no new coverage. See `spec/CLAUDE.md` for the auth helpers,
system-spec setup, and how to run system specs on this machine.

## Domain Overview

```
Customer → Lead → Quote (with Room measurements) → Job → Order(s) → LineItems
```

A **Customer** walks in or calls. A **Lead** is logged for them describing what they're interested in. One or more **Quotes** are created for the lead — each includes room measurements (the estimation tool calculates sq footage and multiplies by labor/material rates to produce line items). If the customer accepts the quote, it converts into a **Job** and the quote's line items are seeded into the first **Order**. A Job can have additional Orders (e.g. change orders, materials orders), and each Order is made up of **LineItems**.

At any point, **ActivityNotes** (a running log/timeline entry) and **Documents** (PDFs, Excel
sheets, photos) can be attached to a Customer, Lead, Job, or Order via polymorphic associations.
These are deliberately separate from the free-text `notes` column on `Quote`/`Order`.

### Naming notes
- "Job" is used instead of "Project" — it matches how contractors actually talk ("I've got 3 jobs this week").
- "Order" is kept as-is rather than renamed to "Invoice."
- "Quote" lives on the Lead (pre-commitment). Orders live on the Job (post-commitment). They are intentionally separate models with different lifecycles.
- **`ActivityNote`, not `Note`** — named to avoid colliding with the existing free-text `notes`
  column on `Quote`/`Order`, which stays a single field on the record; ActivityNote is a separate
  one-to-many log.

---

## Model behavior and gotchas

Columns and associations are in `db/schema.rb` and the model files. This section covers what
they don't say.

- **Customer** is the root: every Lead, Job, Quote, and Order has a non-nullable `customer_id`.
- **Lead** is never deleted on conversion; it stays as the historical record. A Lead can have
  several Quotes (revisions, split scopes) but at most one `accepted`
  (`Quote#only_one_accepted_quote_per_lead`). `Lead#convert_to_job!(quote)` creates the Job from
  the Lead's data (plus the customer's address), creates the first Order seeded from the Quote's
  line items and tax rate, and flips the Lead to `converted`. It raises if the Lead already has a Job.
- **Quote** accepting (status → `accepted`) triggers `convert_to_job!` via `after_save`. Rooms and
  line items are nested attributes (`allow_destroy: true, reject_if: :all_blank`), so the form
  saves everything in one submit. `total_area` treats unsaved rooms (`area` is `nil` until their
  own `before_save`) as `0`.
- **Job** has a nullable `lead_id` (repeat customers can skip the quote flow). Its job-site address
  is separate from the customer's address because the work location can differ from billing.
- **Order** status is independent of Job status (a Job can be "completed" while its Order is still
  "invoiced"). `lead_id` is nullable, kept for reporting only.
- `quote_number` / `order_number` auto-generate on create as `QUO-<year>-<seq>` / `ORD-<year>-<seq>`.
  Subtotal/total and line-item totals are recalculated before save.
- **ActivityNote** rows are Turbo Frames (`turbo_frame_tag activity_note`) so inline edit/delete
  don't reload the page; the row's delete needs `data-turbo-frame="_top"` to escape its own frame.
- **Failed ActivityNote/Document create keeps the user's input** (PR #58). Both controllers
  `include RendersParentShow`: on validation failure they re-render the parent's show page with a
  422 and the invalid record as `@activity_note`/`@document`. The `_section` partials take that as
  an optional `activity_note:`/`document:` local, so the form keeps what was typed and
  `shared/_form_errors` fires. **Any parent show page that renders these sections must pass the
  local through.**
- **Document**: `acceptable_file` requires an attached file of an `ACCEPTED_TYPES` type (PDF,
  XLS/XLSX, JPEG, PNG) under `MAX_SIZE` (50MB). **Active Storage ignores the declared
  `content_type:` and re-sniffs the bytes with Marcel.** PDFs and images get an inline "View"
  link (new tab); images also get a thumbnail, which uses the original blob rather than a variant
  because libvips isn't installed in every dev environment. Other types get "Download".
- **Customer email** has a format validation (blank allowed). `Customer#archive!` uses
  `update_attribute` so a legacy invalid value can't block the automatic archive.

## Deletion Semantics (`dependent:` conventions)

Three `dependent:` strategies are used across the model layer, chosen by what the
child record actually represents — not chosen ad hoc per association:

- **`dependent: :destroy`** — the child has no independent value outside its parent;
  deleting the parent should clean it up. Used for `Customer → leads`, `Customer →
  quotes`, `Lead → quotes`, `Quote → rooms`/`quote_line_items`, `Order → line_items`, and every
  `activity_notes`/`documents` association.
- **`dependent: :restrict_with_error`** — the child is financial/billing data with
  real-world consequences (work performed, money owed) and a `NOT NULL` FK back to the
  parent, so it must never be silently destroyed or orphaned. Deleting the parent is
  blocked until the child is dealt with explicitly. Used for `Customer → jobs`,
  `Customer → orders`, `Job → orders`, `Lead → orders`.
- **`dependent: :nullify`** — the child is independently meaningful and its FK back to
  the parent is nullable, so deleting the parent should just decouple it, not destroy
  or block on it. Used for `Lead → job` (`Job.lead_id` is nullable — a Job and its
  billing history are real, completed work and shouldn't vanish or block Lead cleanup
  just because the originating Lead is removed).

When a model declares more than one `restrict_with_error` association, **declaration
order matters**: `restrict_with_error` is a `before_destroy` callback that `throw(:abort)`s
on the first non-empty association it checks, halting the rest of that model's own
callback chain — so whichever guard is declared first is the one whose message the
caller actually sees. Order them so the most specific/always-true guard comes first
(see `Customer`: `jobs` before `orders`, since every Order requires a Job, so checking
`jobs` first always fires when either condition holds).

**Restrict-before-destroy, always:** the ordering rule above generalizes one level
further — within any single model's `before_destroy` chain, every
`restrict_with_error` association must be declared *before* any `destroy`/`nullify`
one. This isn't just style: a `restrict_with_error` guard reached via another model's
`dependent: :destroy` cascade (e.g. `Customer → leads (destroy)` reaching down into
`Lead → orders (restrict_with_error)`) does not surface its error message on the
top-level record, and — because none of the `transaction` calls involved open a real
savepoint — doesn't cleanly roll back whatever the cascade already did before the
abort (see `docs/archive/TODO-2026-10-20.md` → Model Review → Bugs for the full trace this was found from). Declaring the
restrict checks first on both `Customer` and `Lead` means a blocked delete is caught
immediately, before any cascade that could partially mutate data even starts.

**Customer's archive fallback:** `Customer` is the one model where a blocked delete isn't
just an error — `CustomersController#destroy` tries `@customer.destroy` first, and if
that returns `false` (blocked by the `restrict_with_error` chain above), it calls
`Customer#archive!` instead and shows a different flash message. This works without
re-deriving "does this customer have history" in the view, because the `restrict_with_error`
chain is already the single source of truth for that question. Archived customers are
excluded from default views via `Customer.visible`, but never deleted.

`Customer.status` is string-backed (the other status enums are integer-backed) and mixes two
concepts: `active`/`inactive` is a manual, staff-chosen label with no behavioral effect;
`archived` is system-driven, set only via `Customer#archive!`, and never selectable in the form.

## UX / Workflow Notes

- **Lead + Customer creation on one form** was the original intent (a separate customer-creation step adds friction during a quick walk-in or phone inquiry) but was **never built** — `leads/_form.html.erb` only offers a `customer_id` select of existing customers. Listed in TODO.md under "Needs a product decision" (build it or drop it).
- **Quotes live on the Lead show page** — a "New quote" button opens the quote form, and the page lists all of the lead's quotes. A lead can have several (revisions, or split scopes), but only one can be `accepted`.
- **Lead show page = stage track + Next step** (`leads/_summary`, `leads/_stage_track`): the top card shows where the lead is (New → Contacted → Quoted → Converted/Lost) and one next action, read from the lead's job and quotes before its status (call / new quote / finish or open the open quote / open the job); someone who can't act on it (a viewer; sales on a job) gets a report of who it's waiting on, with no Job Blue fill. Its Reschedule reuses the dashboard popover; `leads/reschedule.turbo_stream.erb` replaces the summary card, a no-op on the dashboard. Layout rules: DESIGN.md → "Lead page".
- **Estimation tool on the Quote form** — a Stimulus-powered room calculator where you enter room name + dimensions. It sums sq footage across all rooms and auto-populates labor and material line items (based on rates you enter). Line items remain fully editable after the tool runs.
- **Quote → Job conversion** is triggered from the Quote show page ("Accept Quote" button).
- **Quote and Order show pages** follow the same pattern through `shared/_record_summary` and
  `shared/_stage_track` (`quotes/_summary`, `orders/_summary`; buttons in `NextStepHelper`). Their
  Next step changes status in one tap: `quotes#mark_sent` and `orders#advance?to=…`, both
  authorized as `update?`. `Order#advance_to` only takes the order's next step
  (`Order::NEXT_STATUS`) and `Quote#mark_sent` only a draft, so a stale page can't skip or undo a
  stage; sending or invoicing fills a blank `issued_date`. Anything else is still an edit.
- **Orders list** (`/orders`, in the sidebar): `OrdersController#index` serves it and
  `/jobs/:id/orders`. `?show=` picks a view from `OrdersController::VIEWS`, which maps to `Order`
  scopes. There is still no top-level Quotes page.
- **ActivityNotes and Documents** use shared partials (`activity_notes/_section.html.erb`,
  `documents/_section.html.erb`) on the Customer, Lead, Job, and Order show pages; only the
  polymorphic target (`notable:`/`documentable:`) changes. The Lead and Order pages pass `compact: true`
  (one-line note box, upload form folded behind "Add file", ghost submits); both open fully when
  the record has errors, so `RendersParentShow` still shows what was typed.
- Dashboard should surface: leads needing follow-up, active jobs, and unpaid/outstanding orders.

---

## Authentication (Phase 5, milestones 1-2.5 — shipped)

Every controller requires a signed-in user, every action/view is role-gated via Pundit
(milestone 2), and admins manage staff accounts in-app (milestone 2.5, see "User Management"
below). SSO is postponed — see "Role-based Authorization" → "Rollout order" below.

- **Session-based**, not token/JWT: a real `Session` row per sign-in, referenced by a signed,
  `httponly`, `same_site: :lax` cookie holding only the session's id
  (`app/controllers/concerns/authentication.rb`, the Rails 8 generator pattern). Sign-out (or
  `User.destroy`) deletes the row, which immediately invalidates the cookie — no revocation list.
  A password reset deletes all of the user's rows, signing out every device.
- `Current` (`ActiveSupport::CurrentAttributes`) holds the resolved `session`/`user`, resolved once
  per request via `resume_session`.
- `before_action :require_authentication` runs everywhere by default; opt out per action with
  `allow_unauthenticated_access only: [...]`. Unauthenticated requests redirect to
  `new_session_path`, and `after_authentication_url` sends the user back where they were headed.
- `SessionsController#create` uses `User.authenticate_by(email:, password:)` — constant-time even
  when the email doesn't exist, unlike `find_by(...)&.authenticate` — and is `rate_limit`ed
  (10 attempts / 3 minutes; a no-op in test, which runs on `:null_store`). "Remember me" is just
  cookie persistence: `cookies.signed.permanent` vs a session cookie.
- `PasswordsController` always shows the same flash whether or not the email exists, so it can't
  enumerate accounts. Reset tokens come from `generates_token_for :password_reset, expires_in:
  15.minutes` — no token column, and salted with the password hash so a token also dies the
  moment the password changes.
- `PasswordsMailer#reset` uses `deliver_later`; test env sets `queue_adapter = :test` so specs
  assert with `have_enqueued_mail`.
- Auth pages render through `layouts/auth.html.erb` (centered card, no sidebar) — an
  authenticated-only sidebar on the sign-in page would be backwards.
- `password` validates `length: { minimum: 8 }, allow_nil: true` — `allow_nil` so updating a
  User without touching the password doesn't fail the length check.
- **A blank password is silently ignored, not rejected:** `has_secure_password` skips `""`, so
  `update(password: "")` succeeds without changing anything. Pages that set a password
  (`PasswordsController`/`AccountSetupsController#update`) therefore save with
  `save(context: :password_change)`, which turns on `User`'s `presence: true, on:
  :password_change` rule. Any future "change my password" page must do the same.
- No public sign-up: `db/seeds.rb` creates one demo user per role (`admin@`, `pm@`, `sales@`,
  `viewer@jobdeck.test`, password `jobdeck-demo`, or `SEED_PASSWORD`, which production requires),
  and every other account is created by an admin (see "User Management" below). The seeded
  business data is date-relative; `bin/rails db:seed:replant` refreshes it, and
  `spec/db/seeds_spec.rb` renders every page with it. The free-text
  `assigned_to`/`author`/`uploaded_by` fields are **not** yet backed by `user_id` (tracked in
  TODO.md; it's also what would let notes/documents be limited to their author).

## Role-based Authorization (Phase 5, milestone 2 — shipped)

The intent is to make Jobdeck a real, multi-user product other construction businesses could run,
and a portfolio piece that demonstrates RBAC done properly.

### Role-based views and permissions

- Roles: **viewer**, **sales**, **project_manager**, **admin** (integer-backed enum on `User`,
  `viewer` deliberately `0` so a user created without an explicit role lands at the
  least-privileged one).
  - `admin` — full access, user management, settings.
  - `project_manager` — full access to customers/leads/quotes/jobs/orders, no user management.
  - `sales` — customers, leads, quotes; read-only on jobs/orders.
  - `viewer` — read-only across the board (e.g. an owner who just wants dashboards).
- Authorization layer via **Pundit** (`app/policies/`) — one policy per model
  (`Customer`/`Lead`/`Quote`/`Job`/`Order`/`User`), plus `ActivityNote`/`Document` for the two
  polymorphic ones. `authorize` in every controller action, `policy_scope` on every index.
  `ActivityNote`/`Document` authorize on role alone (any role except viewer), independent of
  the parent record's own policy — e.g. `sales` can still log a note on a Job despite being
  read-only on Jobs otherwise. No per-user ownership yet (`author`/`uploaded_by` are free text),
  so this can't be narrowed to "your own notes."
- **Role-based views** — nav, action buttons (Edit/Delete/"Accept Quote"/"New X"/"New quote"),
  and the ActivityNote/Document "add" forms show/hide via `policy(record).action?` in views (a
  class-level `policy(Model).create?` where there's no instance yet). No ad-hoc role checks. Nav
  itself needs no gating — every role has `index?`/`show?` on Customer/Lead/Job.
- Deny-by-default: `ApplicationPolicy`'s predicates all default to `false`, so a missing policy
  method means no access.

### Rollout order

1. ~~User model + session-based login/logout + password reset.~~ **Shipped** (see above).
2. ~~Roles enum + Pundit policies + `authorize` / `policy_scope` everywhere.~~ **Shipped.**
3. ~~Role-based view gating (nav + buttons + sections).~~ **Shipped.**
4. ~~User Management UI.~~ **Shipped** (PR #98, see "User Management" below).
5. SSO (OmniAuth + Google Workspace, then Microsoft Entra ID, then SAML 2.0) — **postponed,
   long-term/portfolio item, not a near-term deployment need.** It exists to let *other*
   construction businesses bring their own identity provider once Jobdeck is multi-tenant; a
   single store's handful of staff accounts don't need federated identity, and the
   password+session auth (milestone 1) plus roles/Pundit (milestone 2) already cover them.
   Decided 2026-10-18 while scoping a near-term single-store deployment. Reopen this once
   there's a second business running Jobdeck, or a specific partner asking for their own IdP.
   The design itself (`Identity`/`Authentication` join model keyed on `user_id`/`provider`/`uid`
   so a User keeps a local password fallback alongside any linked SSO identity; JIT
   provisioning at `viewer`; optional "SSO only" mode) is unchanged from the original plan —
   nothing below is a decision reversal, just a reordering.

## User Management (Phase 5, milestone 2.5 — shipped, PR #98)

An admin creates and edits staff accounts (email + role) in-app, so a store can onboard its own
staff without `rails console`.

- `UsersController` (index/show/new/create/edit/update), admin-only via `UserPolicy` and the
  usual `authorize`/`policy_scope` pattern.
- The admin form sets **email + role only — never a password**:
  - `password_digest` is `NOT NULL` and `has_secure_password` requires a password on create, so
    `create` sets a throwaway `SecureRandom.alphanumeric(20)` password nobody is shown, then
    sends `UsersMailer#invite` (`deliver_later`) with a set-password link.
  - The link uses its **own token purpose**, `:account_setup`, with a **7-day expiry** (vs. 15
    minutes for `:password_reset`), since an invite may sit unopened for a day or two. Same
    `password_salt` salting, so the link dies once the real password is set.
  - `AccountSetupsController` (unauthenticated, `layouts/auth`) handles the link: it sets the
    password and signs the user in.
  - After that, passwords are self-service only (forgot-password flow). No admin can see or set
    someone else's password.
- **An admin can't change their own role** — `UsersController#update` rejects it, because a sole
  admin demoting themselves would leave no way to recover admin access.
- The sidebar's admin-only "Users" link is the one nav item with role gating; every other one is
  visible to all roles.
- **Deferred (YAGNI):** deleting/deactivating a user. `User` has no `deactivated_at`/status
  concept (unlike `Customer.status`). Reopen when someone actually leaves the company.

## Planned: Design Quality Pass (Phase 7)

**Unblocked** — it waited on roles + view gating (they change the nav and buttons these reviews
judge), which shipped in PRs #92/#93. A scored critique/audit/polish pass over the surfaces a portfolio reviewer
sees first, judged against [`DESIGN.md`](DESIGN.md) and [`PRODUCT.md`](PRODUCT.md) rather than
taste. The item list, targets, and exact `/impeccable` commands live in
[`TODO.md`](TODO.md) → "Phase 7 — Design Quality Pass". In short: critique the dashboard, bring
the stock `public/` error pages onto the theme, audit the quote estimation editor, and decide the
unused `accent` token. Any token or component change re-runs `/impeccable document` in the same PR
so DESIGN.md stays in sync with `application.css`.

## Planned: Agent API (Phase 8)

AI agents get a versioned JSON API and an MCP server, so they can work in Jobdeck as a real user.
Planned 2026-12-22 during a review of the front-end architecture: agent access is backend work,
so it doesn't depend on which view layer the app uses. The work list is in
[`TODO.md`](TODO.md) → "Phase 8 — Agent API". The decisions behind it:

- **An agent acts as a user, never as a superuser.** Each request carries a per-user API token,
  and the API runs `authorize` / `policy_scope` like the HTML controllers, so an agent acting for
  a `sales` user has exactly `sales` permissions. No agent-only roles or policy branches; a
  viewer's token is read-only automatically.
- **Tokens open the API and MCP only, never the HTML app.** They're stored as a digest, shown
  once, and revocable. The cookie session stays the only way into the HTML app.
- **`Current.user` is delegated to `Current.session`,** so token auth can't assign it. Add a
  `Current.api_token` attribute and resolve `user` from whichever of the two is set, so Pundit
  (`current_user` → `Current.user`) and attribution see the same user.
- **Its own namespace, not the scaffold JSON.** The API lives under `Api::V1`, on a base controller
  that inherits `ActionController::API`. The scaffold `format.json` branches and jbuilder views
  get deleted (TODO R11): they only work with a browser session and are shaped around pages.
- **Tools are shaped around tasks, not screens**: today's follow-ups, logging a note,
  rescheduling a follow-up, drafting a quote from rooms, orders waiting on payment. They reuse
  the scopes the dashboard uses (`Lead.follow_up_due_today`, `Order.awaiting_payment`, …), and
  their names and descriptions speak the trade (PRODUCT.md → "Speak the trade").
- **The MCP server uses the official Ruby SDK (`mcp` gem)** over Streamable HTTP inside the Rails
  app. Its tools call the same code as the API endpoints, not the API over HTTP. OAuth comes only
  if a hosted agent needs it.
- **Attribution comes first.** The `assigned_to`/`author`/`uploaded_by` → `user_id` migration
  (TODO.md "Next up") lands before any write tool, and each API change records its token, so it's
  always clear what an agent did and for whom.
- **Drafting a quote needs the estimator on the server.** Rooms only become labor and material
  line items in `quote_form_controller.js#populateLineItems`; the server just recalculates
  totals, so a quote-drafting tool needs that rule in Ruby.

## Planned: Measurements and Work Orders (Phase 9)

An estimator saves what they measured on site, and whoever builds the quote picks that measurement
from a dropdown to fill it in. Installers then get their own login that shows only the work orders
sent to them. Planned 2026-12-24, not started. The work list is in [`TODO.md`](TODO.md) → "Phase 9 —
Measurements and Work Orders". The decisions behind it:

**Measurements**

- **One `Measurement` per site visit, on the Lead,** with many typed `MeasurementItem` areas
  (`flooring: 0, drywall: 1, subfloor: 2`). It has to exist before the quote does; any quote on the
  same lead can use it (`quotes.measurement_id`, nullable, validated to be the same lead's).
- **`measured_by` is a real `User`,** not free text. `User` gets a nullable `name` and
  `display_name` (name, else email), since a dropdown of emails is hard to read.
- **All types share the same columns:** `name`, `length`, `width` (labelled "Height" for drywall),
  `openings` (sq ft subtracted, drywall only), `remove_material` (blank = nothing to remove),
  `install_material`, `area`, `notes`. Per-type differences live in one constant on
  `MeasurementItem`. Framing comes later: it's measured in linear feet, so it also needs an optional
  `width` and its own quantity rule.
- **The fill-in rule is Ruby** (`Measurement#quote_line_items_attributes`), so the agent API can
  reuse it. Areas are grouped by type and material into remove labor, install labor and material
  lines, at $0. **Prices are typed on the quote;** a price list may come later.
- **Only flooring areas become the quote's Rooms.** Drywall and subfloor would double-count the
  floor in "Total area", which the rate tool uses.
- **The quote gets a copy.** Editing or deleting a measurement never changes an existing quote
  (measurement → quotes is `:nullify`; lead → measurements and measurement → items are `:destroy`).

**Installers and work orders**

- **Installers don't measure.** Admin, project manager and sales do (`MeasurementPolicy` follows
  `QuotePolicy`). Work orders are for installing only, and belong to a Job.
- **Adding `installer: 4` isn't safe until the policies are rewritten.** They say "everyone except
  viewer" (`!user.viewer?`) and every read is `true`, so an installer would be able to edit customers
  and quotes. Every policy and `Scope` must name the roles it allows first.
- **The dashboard must send installers to their work orders,** because `user_not_authorized`
  redirects to root and would loop.
- **`WorkOrder`** has an installer, status (draft/sent/completed/cancelled), start date,
  instructions and `sent_at`. Its items copy the accepted quote's measurement (or the quote's labor
  lines when there is none) and **have no price columns**, so prices can't leak.
- **Sending emails a link** (`deliver_later`). The installer signs in and sees it read-only, with the
  site address and the customer's name and phone. Drafts and other installers' work orders stay
  hidden, and the office marks it completed.

---

## Design System

The UI has been fully rebuilt on **daisyUI**. Built on `feature/ui-foundation-prep`
(16 chunked steps), then retinted on `feature/navy-blue-theme`; both merged to `main`
via PR #42 (2026-09-18) — the navy + blue palette below is what's actually live, not a
trial. This section is the durable reference; the design intent and full build history
live in `~/.claude/plans/using-the-design-skill-immutable-hippo.md` (original design
plan) and `~/.claude/plans/let-s-tackle-the-ui-ux-fancy-pnueli.md` (chunked execution
plan + what actually shipped at each step) — neither covers the post-merge palette swap
or the two small table polish items below, which happened after that plan finished.

### Theme & rule

- One custom daisyUI theme, `jobdeck` — "navy + blue CTA" — defined entirely in
  `app/assets/tailwind/application.css` via `@plugin "./daisyui-theme.mjs"`. Light only
  for now; every color reference in view code is a semantic token (`bg-base-200`,
  `text-base-content`, `badge-success`, …), never raw hex or Tailwind's default scales,
  so a `jobdeck-dark` theme is a later drop-in with zero view changes.
- **Rule: always use daisyUI's semantic classes, never `amber-*`/`gray-*`/raw hex in a
  view.** (`amber-*` was the pre-redesign accent — if you see it, it's a regression.)
- Font is self-hosted **Public Sans** (`app/assets/fonts/public-sans/`, variable weight) — no
  external font requests, works offline on a job site. It replaced Inter in 2026-12; Atkinson
  Hyperlegible Next was the runner-up (see DESIGN.md → Typography).
- The original redesign shipped an "industrial slate + safety orange" palette first
  (primary `#EA580C`); it was retinted to navy + blue right after, on its own branch,
  precisely so the contrast/badge-variant work below didn't need re-checking per
  resource. The orange values still exist in git history (`cdc4e38` on
  `feature/ui-foundation-prep`) if ever needed again, but nothing on `main` uses them.

| Role | Hex | Used for |
|---|---|---|
| `base-100` / `base-200` / `base-300` | `#FFFFFF` / `#F8FAFC` / `#E2E8F0` | cards & tables / app canvas / hairline borders |
| `base-content` | `#0F172A` | body text (muted text is `text-base-content/70`) |
| `primary` | `#0369A1` | primary actions / CTA — white button text measures 5.93:1 |
| `secondary` | `#334155` | secondary buttons / quiet emphasis |
| `accent` | `#075985` | hover/active state on primary |
| `neutral` | `#0F172A` | sidebar (navy) |
| `info` / `success` / `warning` / `error` | `#1D4ED8` / `#15803D` / `#B45309` / `#B91C1C` | status badges — see `ApplicationHelper::STATUS_VARIANTS` for the status → variant map. `error` darkened from `#DC2626` (PR #54) — the lighter value failed WCAG AA on `badge-soft`/`alert-soft` (4.27:1) |

### Shared components (`app/views/shared/`)

`_page_header` (breadcrumb + H1 + action slot — suppresses the breadcrumb entirely when
its last segment duplicates the title), `_form_container`, `_form_errors`
(`role="alert"`, autofocused, links each error to its field), `_field` (label/input/
select/textarea + hint/error — not used by the 12-column line-item/room editor rows,
those stay hand-written because they're the JS-templated ones), `_card`, `_table`
(optional `footer:` for a real `<tfoot>` totals row; every table renders through this one
partial, so its rows are zebra-striped app-wide via a single CSS rule —
`.table tbody tr:nth-child(even)` in `application.css`, `color-mix()` off `base-content`
rather than daisyUI's own `table-zebra` class so the stripe doesn't reuse `base-200`,
which is already the page canvas color), `_detail_list`, `_stats`, `_badge`,
`_row_actions` (the kebab menu — daisyUI's Popover API, not JS; the trigger button is
centered in its column, not right-aligned), `_empty_state`, `_flash`. Plus
`layouts/_sidebar` and `layouts/_navbar` for the app shell.

Note the two block-rendering partials' calling convention: `render "shared/card", { title:
"X" } do ... end` (bare string + plain hash), **not** `render partial:, locals:` — the
latter doesn't support a block the same way. See `shared/_card.html.erb`'s own comment.

### Helpers (`app/helpers/application_helper.rb`)

`status_badge(record)`, `format_date`, `format_currency`, `format_address`, `tel_href` (every
`tel:` link goes through it; an extension is dialed after a pause), `btn` (daisyUI button
wrapper), `nav_link`/`nav_section_active?`/`SECTION_CONTROLLERS` (a nested resource, e.g. a
Quote, still highlights its parent Leads nav item).

### Required fields (`field_required?` + `aria-required`)

Every `shared/_field` works out on its own whether it's required. It then shows a red `*` in
the label (`aria-hidden`, explained by `_form_container`'s "Fields marked * are required") and
sets `aria-required="true"` on the control.

- **Why a custom helper (`field_required?`), not a per-form flag:** the marker is derived
  from the model's own validations, so it can't drift from what the server actually enforces.
  It returns true for an unconditional `presence` validation, and false for one carrying
  `if`/`unless`/`on`/`allow_nil`/`allow_blank`, since those aren't always required.
  - For a `*_id` foreign key it reads the `belongs_to` reflection's `optional` flag instead,
    because in Rails 8.1 `belongs_to`'s own presence validator carries an internal `if:`.
    So `Lead#customer_id` is required and `Job#lead_id` isn't.
  - A form can still override the result with the partial's `required:` local
    (`required: true` / `false`) when the derivation is wrong for that one form.
- **Why `aria-required`, never the native `required` attribute:** native `required` makes
  the browser block a blank submit and show its own tooltip. The request never reaches the
  server, so `shared/_form_errors` (the focused, linked error summary, PRs #54/#61) never
  renders. PRs #63/#64 shipped native `required` and broke three system specs on `main` that
  way. `aria-required` still tells screen readers the field is required, without triggering
  browser validation.
  - The hand-written Document file input (`documents/_form`) follows the same rule.
  - `spec/views/shared/field_spec.rb` fails if native `required` comes back.

### App shell & JS

- `layouts/application.html.erb`: daisyUI `drawer` — a permanent sidebar rail `>=lg`,
  a toggleable overlay drawer below it, from one markup (`lg:drawer-open`). Skip link,
  `<html lang="en">`, `aria-label` on both nav landmarks.
- `app/javascript/controllers/drawer_controller.js` — a11y layer on top of the
  checkbox-driven drawer (focus management, Escape-to-close, `aria-expanded`); the
  drawer itself needs no JS to open/close.
- `quote_form_controller.js` / `order_form_controller.js` (the estimation tool, dynamic
  room/line-item rows) are unchanged by the redesign — only the row markup's classes
  were reworked to stack on mobile, every `data-*` hook they depend on was preserved.
- `dropdown_controller.js` and `hello_controller.js` were deleted (fully replaced by
  `shared/_row_actions` and dead scaffold, respectively).

### Root / dashboard

`root "dashboard#show"` (was `customers#index`), titled "Today". `DashboardController` shows
follow-ups split into due today (`Lead.follow_up_due_today`) and overdue (`Lead.follow_up_overdue`),
active jobs (`Job.active_status.by_urgency`: running over first, then nearest end date), and orders split two ways: waiting on payment
(`Order.awaiting_payment`, invoiced, most overdue first) and not yet billed (`Order.to_bill`,
draft/confirmed). Each is a 5-row preview with a true total count in its card header (no stat
strip); the order cards also show their dollar total. Drafts are deliberately not counted as money
owed. Each "View all" links to the index
pre-filtered with Ransack params (integer enum values; the order cards use
`orders_path(show: …)`), and
the Leads index says when a follow-up filter is applied. Layout rules: DESIGN.md → "Dashboard".

**Time zone:** `config.time_zone = "Eastern Time (US & Canada)"` (`config/application.rb`). Every
"today" (`Date.current`, the follow-up scopes, `follow_up_days_late`/`days_over`/`days_overdue`) is the
business's day; under the old UTC default the dashboard rolled over to tomorrow at 8pm Eastern
(`spec/requests/business_time_zone_spec.rb` pins it at 10:30pm). Always use `Date.current` /
`Time.current`, never `Date.today` / `Time.now`, which ignore the zone. One zone for the whole app
for now; a per-business zone is the multi-tenant follow-up.

### Search & Pagination (Ransack + Pagy)

Wired into the **Customer, Lead, Job, and Order index pages** (Job via PR #56) — the `Quote` index
is still a plain unfiltered/unpaginated `render @collection`, only listed nested under a Lead.

- Controller pattern: `@q = Model.ransack(params[:q])` then `@pagy, @records =
  pagy(@q.result(distinct: true))`. Every ransack-able model needs explicit
  `ransackable_attributes`/`ransackable_associations` class methods — Ransack raises
  `Ransack::InvalidSearchError` without them (a deliberate security allow-list, not boilerplate
  you can skip).
- View pattern: `search_form_for @q do |f| ... end`, then `@pagy.series_nav if @pagy.pages > 1`
  below the results.
- **Pagy 43.x is a full rewrite** of the classic docs most tutorials show — there's no
  `Pagy::Backend`/`Pagy::Frontend`/`pagy_nav` helper in this version. `Pagy::Method` is included
  in `ApplicationController`; `pagy(collection)` returns `[pagy_instance, collection]`; the nav
  method (`series_nav`) is called directly on that instance in the view.
- **Real bug found and fixed**: Ransack's `_eq` predicate on an integer-backed `enum` column
  (e.g. `Lead.status`) doesn't know about Rails enums — it naively casts a non-numeric string
  label via `String#to_i` (`"contacted".to_i == 0`), so a `<select>` built from
  `Lead.statuses.keys` silently matched "new" leads regardless of what was picked, with no error.
  Fix: build the `<select>` from `Lead.statuses` **values** (the integers), not the keys — see
  `leads/index.html.erb` and its regression spec in `leads_spec.rb`. Worth checking for the same
  trap on any future enum-column filter.

### Not done yet

- **Dark theme** — the token structure supports it, no `jobdeck-dark` theme exists yet.
- **Ransack/Pagy on the Quote index** — see "Search & Pagination" above.
- **`tax_rate`'s "0.13 for 13%" input format** — flagged as confusing during the redesign
  (got a clarifying hint, not a semantics change) — actually accepting "13" would need a
  `before_validation` normalization and touches both Quote's and Order's show pages.

---

## Deploying to Prod

**Not deployed yet.** Decided 2026-11-25: Jobdeck goes live first as a **portfolio demo**, and
later becomes a real store's live system. Choices are made so the demo setup grows into the
live one without a rewrite.

### Current state (checked 2026-11-16)

- The production image builds cleanly from `main` (`docker build`, ~1 GB). Rails 8 generated the
  Dockerfile, `bin/docker-entrypoint` (runs `db:prepare` on boot), `config/deploy.yml` and
  `.kamal/secrets`. The image runs as a non-root user behind Thruster, and includes libvips.
- Solid Queue/Cache/Cable all live in Postgres (no Redis). Jobs run inside Puma
  (`SOLID_QUEUE_IN_PUMA`), which is fine on one server.
- Health check at `/up`, logs to stdout, GitHub Actions CI (brakeman, bundler-audit, rubocop,
  tests). `config/master.key` is gitignored and dockerignored.

### Target stack

| Piece | Choice | Notes |
|---|---|---|
| Server | One AWS **EC2** `t3.small` (x86, to match `builder: arch: amd64`) + an Elastic IP | Chosen over a cheaper VPS for the AWS experience. About $15–20/month on demand (prices from memory; check before buying). |
| Deploy | **Kamal** | Already set up. Uses Kamal's local registry (the `localhost:5555` in `deploy.yml`), which pushes the image over SSH, so no Docker Hub/ECR account. |
| HTTPS | Kamal proxy + Let's Encrypt | `proxy: ssl: true, host: <domain>`, plus `assume_ssl`/`force_ssl` in `production.rb`. |
| Database | **Postgres 17** as a Kamal accessory on the same server, data on a persistent volume | Needs the four databases from `database.yml` (`jobdeck_production` + `_cache`/`_queue`/`_cable`). |
| DB backups | Nightly `pg_dump` to S3 | |
| Uploaded files | **S3** via Active Storage (adds `aws-sdk-s3`) | The industry standard. Bucket accessed by an IAM user scoped to that one bucket. |
| Email | **Resend** over plain SMTP (no gem) | Easiest for a first setup: verify the domain with a few DNS records, free tier covers invites/resets. SES was skipped because new accounts start in a sandbox that needs an AWS request to leave. Switching later is just new SMTP settings. |
| Domain | User's own domain (to be bought) | DNS points at the Elastic IP and verifies Resend. |

**When it becomes a live store:** move Postgres to **RDS** (automatic backups, point-in-time
restore, roughly $15–25/month more). The app only needs a new `DB_HOST`. Set an AWS billing alarm
before creating anything.

### Plan, in order

1. **Security fixes PR**, found in a full review on 2026-11-15:
   - uploaded documents are readable signed-out via their Active Storage link, which never
     expires; serve them through an authenticated, `authorize`d controller instead;
   - a blank password is accepted by `AccountSetupsController`/`PasswordsController#update`;
   - a password reset doesn't destroy the user's existing sessions;
   - only sign-in is rate-limited, not password reset or account setup.
   - Optionally: turn on the CSP (the initializer is all commented out), and lock quote/order
     number generation (two simultaneous creates can collide on the unique index).
2. **Production config PR**:
   - `force_ssl`/`assume_ssl`, `secure:` session cookie, `config.hosts`;
   - mailer host, SMTP settings, and a real `ApplicationMailer` sender (it's `from@example.com`).
     Email must work before launch: invites and resets are the only way staff get accounts;
   - database host/password from env (`database.yml` production still points at `localhost`);
   - Active Storage service → S3 (`production.rb` uses `:local` today);
   - seeds: demo business data only on request. Today `db:seed` on an empty production database
     creates the fake business along with the users, which the live store won't want.
3. **AWS + DNS setup**: billing alarm, EC2 + Elastic IP + security group (22/80/443), S3 bucket +
   scoped IAM user, DNS records for the server and Resend.
4. **Fill in `config/deploy.yml`** (still has placeholder server `192.168.0.1`; set the domain,
   proxy SSL, Postgres accessory, `DB_HOST`, secrets), then `kamal setup` and seed the demo users
   with `SEED_PASSWORD`.
5. **After launch**: nightly backups to S3, a free uptime monitor, free-tier error tracking (none
   is set up today).
