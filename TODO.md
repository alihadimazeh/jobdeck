# Jobdeck — Task Tracker

Open work only. When an item ships, delete it here in the same PR; the PR and git history are
the record. Durable lessons go in CLAUDE.md (or a code comment), not in this file.
Everything completed through PR #98 (2026-10-20) is in
[`docs/archive/TODO-2026-10-20.md`](docs/archive/TODO-2026-10-20.md), including the full bug
traces CLAUDE.md links to.

## Next up

- [ ] **Migrate `assigned_to` / `author` / `uploaded_by` free text to `user_id` references.**
      Touches Lead, Job, ActivityNote, and Document forms and views. Unblocked since roles and
      Pundit shipped (PRs #92/#93). It's also what would let ActivityNote/Document permissions
      narrow to "your own" notes; today any non-viewer role can edit any of them. The agent API
      (Phase 8) waits on it, so every change an agent makes is attributable to a user.

## Review findings (2026-11-15)

From a full review of front-end, back-end, design and security. Items marked **(reproduced)**
were confirmed with a throwaway spec; the rest were found by reading the code.

**Where to start:** R3 → R4 first. Each is a small change and a bug a user can hit
today; one PR each, with a regression spec. Then R5 and R6 together as a "ready to deploy" pass,
since they only matter once the app is reachable from outside. R7–R9 are quick hardening that can
ride along with that pass. R10 needs a decision before any code. R11–R16 are cleanup; batch them
into one or two small PRs whenever convenient.

### Fix first (user-facing bugs)

- [ ] **R3 — Quote status is freely editable, breaking the conversion invariant. (reproduced)**
      The edit form exposes `status`, so an accepted quote can be set back to "rejected" while
      its lead stays converted with a job. Accepting a second quote through the edit form then
      raises `RuntimeError` out of `QuotesController#update` (a 500). Accepted quotes also stay
      editable, so their line items can drift from the order they seeded. Drop `accepted` from
      the form's select (accept only via the Accept button), lock accepted quotes against
      edits, and make `update` handle the conversion error like `accept` does.
- [ ] **R4 — Estimation tool can silently drop the Labour row. (reproduced)**
      `quote_form_controller.js#populateLineItems` adds two rows using `Date.now()` as each
      row's index. When both land in the same millisecond they share an index and the server
      keeps only the last one (saved "Materials" only, total 300 instead of 500). 21 of 100
      repeated clicks collided in a real browser; a first click on a cold page did not. Use a
      counter instead of `Date.now()` (same in `addRoom`/`addLineItem` and
      `order_form_controller.js`), and extend the system spec in `quotes_ui_spec.rb` to save
      and assert both rows persist.

### Before deploying anywhere reachable

- [ ] **R5 — Uploaded documents are readable without signing in. (reproduced)** A signed-out
      request to a document's `rails_blob_path` returns the file. The signed link never
      expires, so anyone it's forwarded to can open contracts and invoices. Serve files through
      a controller that requires authentication (and `authorize`s the Document) instead of
      linking to Active Storage's public routes.
- [ ] **R6 — Production config is still at Rails defaults** (`config/environments/production.rb`):
      - enable `force_ssl` / `assume_ssl`, and set `secure:` on the session cookie in
        `Authentication#start_new_session_for`;
      - set `config.hosts`;
      - mailer host is `example.com` with no SMTP, so invite and reset links would be dead;
      - `config/deploy.yml` still has the placeholder server and registry.
- [ ] **R7 — Rate-limit password reset and account setup.** Only `SessionsController#create` is
      limited; `PasswordsController#create` can be used to spam reset emails.
- [ ] **R8 — Turn on a Content Security Policy.** The initializer is entirely commented out.
      Two inline bits block a strict policy and need moving first: the `onclick` in
      `shared/_flash.html.erb` (make it a Stimulus action) and the inline `style=` anchor names
      in `shared/_row_actions.html.erb`.
- [ ] **R9 — Quote/order numbers can collide.** `assign_order_number` / `assign_quote_number`
      read the max and add one with no lock, so two simultaneous creates hit the unique index
      and 500. The string `maximum` also sorts wrongly past 9999 in a year. Use a lock or a
      sequence, and compare numerically.

### Needs a decision

- [ ] **R10 — Sales can create a job and order by accepting a quote. (reproduced)**
      `QuotePolicy#accept?` is `update?`, so a sales user's accept creates both despite being
      read-only on jobs and orders. Either keep it and document it in CLAUDE.md as intended, or
      restrict `accept?` to admin/project_manager. Add the case to `role_gating_spec.rb` either
      way.

### Cleanup

- [ ] **R11 — Dead JSON branches.** `POST /customers.json` raises `ActionView::MissingTemplate`
      (reproduced); the same scaffold `format.json` branches exist for orders, activity notes
      and documents with no templates. Delete the branches and the leads/jobs/quotes jbuilder
      views. The agent API (Phase 8) won't reuse them: they only work with a browser session,
      and it gets its own `Api::V1` controllers and views.
- [ ] **R12 — `bin/ci` doesn't run RSpec.** `config/ci.rb` runs only `bin/rails test`, so the
      local CI command skips the whole RSpec suite. GitHub Actions runs both. Add a
      `bundle exec rspec` step.
- [ ] **R13 — `users.role` is nullable.** Add `null: false` to match the enum's default.
- [ ] **R14 — Small controller tidy-ups.** `set_notable` and `set_documentable` are the same
      method in two controllers (extract a concern); `QuotesController#accept` shows raw
      exception messages to the user; changing a job's customer leaves its orders on the old
      customer.
- [ ] **R15 — Line-item totals in the browser use floats.** Stored values are right (the server
      recalculates with decimals), but the on-screen preview can differ by a cent. Round in
      cents in `quote_form_controller.js` / `order_form_controller.js`.
- [ ] **R16 — Stale comments.** `application.css` still calls the navy palette a "trial", and
      `config/initializers/pagy.rb` describes `Pagy::Frontend`/`pagy_nav`, which don't exist in
      Pagy 43.

## Phase 7 — Design Quality Pass (Impeccable)

A scored design review of the surfaces a portfolio reviewer sees first, judged against
[`DESIGN.md`](DESIGN.md) and [`PRODUCT.md`](PRODUCT.md) rather than taste. One branch + PR per
item, off `origin/main`. If an item changes a token or component, re-run `/impeccable document`
in the same PR so DESIGN.md stays in sync with `application.css`.

- [ ] **P7.1** — Dashboard (`app/views/dashboard/show.html.erb`), in progress. Critiqued five
      times (20 → 23 → 25 → 24 → 25 out of 36; snapshots in `.impeccable/critique/`), fixes in PRs
      #102–#115: now a "Today" sheet with due-today/overdue follow-ups, urgency-sorted active
      jobs, and owed vs to-bill money, on Eastern time. Still open from the 4th and 5th critiques:
      - **P1 Act on today:** rescheduling a follow-up from its row shipped. Still no way to close
        a follow-up (mark the lead lost/converted) or mark an invoice paid from the dashboard.
      - **P2 Severity hierarchy:** cards follow time of day, so 40-day-overdue money sits last;
        Due Today's "Quoted" badge shares the lateness amber. Show lead status as muted text,
        keep amber for lateness, consider an overdue-money summary up top.
      - **P2 Relative dates:** rows say "Due Oct 24, 2026" for today and zero-pad ("Nov 03");
        DESIGN.md wants "today" / "tomorrow" / "Nov 3", year only when not current.
      - **P2 Money drill-down:** the money cards stop at 5 rows with no "View all" (tied to the
        top-level Orders decision below).
      - **P3 Call links:** `tel:` appends an extension's digits to the number; dial with a
        pause or drop the extension.
      - **P2 Same-titled jobs on phones:** the Jobs landing at 375px shows only title + Ends,
        so two "Kitchen Renovation — Mitchell Residence" rows can't be told apart. Add a muted
        second line (site or customer).
      - **P2 Amber overload:** "Quoted", "N days late", "N days over" and "Invoiced" share one
        amber; a Quoted lead in Due Today looks late. Overlaps the severity item above.
- [ ] **P7.2** — `/impeccable polish public`. The Rails error pages (`400`, `404`,
      `406-unsupported-browser`, `422`, `500.html`) are still stock. They sit outside the
      Tailwind pipeline, so like `layouts/mailer.html.erb` they must hardcode hex. Add them to
      the hand-update list in `app/views/CLAUDE.md`, and consider extending
      `spec/views/stale_palette_spec.rb` to `public/`.
- [ ] **P7.3** — `/impeccable audit app/views/quotes`. The estimation editor is the signature
      feature and the most complex layout. Check a11y, responsive behavior, and performance;
      keep every `data-*` hook `quote_form_controller.js` depends on.
- [ ] **P7.4** — Decide the unused `accent` token (`#075985`). Described as primary's hover
      color, but no view uses it (daisyUI darkens the button's own color instead). Wire it in or
      remove it, then update the `application.css` comment, CLAUDE.md's palette table, and
      DESIGN.md.
- [ ] **P7.5** — After P7.1: critique the next surfaces in reviewer order (Lead show with its
      quotes, Quote show / Accept, Job show with orders, Customer index). One critique + polish
      PR per surface.
- [ ] **P7.6** — Quiet the detector's known false positives before `/impeccable hooks on`:
      every hit in `app/assets/builds/tailwind.css` is compiled daisyUI output. (The
      `overused-font` hit on Inter went away when the app switched to Public Sans.) Use `/impeccable hooks
      ignore-rule` / `ignore-file`.

## Phase 8 — Agent API (JSON API + MCP server)

Let AI agents work in Jobdeck the way staff do: through a versioned JSON API and an MCP server,
acting as a real user and limited by that user's Pundit permissions. Planned 2026-12-22; the
design is in CLAUDE.md → "Planned: Agent API (Phase 8)". One branch + PR per item, off
`origin/main`, each with request specs per role. Starts after the `user_id` migration in
"Next up", so every change an agent makes is attributable.

- [ ] **P8.1** — API tokens. An `ApiToken` model (`belongs_to :user`, a name, a digest of the
      token, `last_used_at`, optional `expires_at`): show the raw token once, store only the
      digest, and allow revoking it. An `Api::V1::BaseController` on `ActionController::API`
      reads `Authorization: Bearer` (no cookie session, no CSRF) and is `rate_limit`ed.
      `Current.user` is delegated to `Current.session`, so add `Current.api_token` and resolve
      the user from whichever one is set; Pundit then works unchanged through `current_user`.
      Open: does each user create their own tokens, or does an admin issue them?
- [ ] **P8.2** — Read endpoints for what the dashboard shows and what an agent needs to look
      up: follow-ups due today and overdue (`Lead.follow_up_due_today` / `follow_up_overdue`),
      active jobs (`Job.active_status.by_urgency`), orders waiting on payment and not yet billed
      (`Order.awaiting_payment` / `to_bill`), plus show and search for customers, leads,
      quotes, jobs and orders. `policy_scope` on every list, `authorize` on every record.
      Render with jbuilder (already in the Gemfile) under `app/views/api/v1/`.
- [ ] **P8.3** — Task-shaped writes: log an activity note on a customer, lead, job or order;
      reschedule a lead's follow-up; create a lead; draft a quote from rooms and rates. The
      quote draft needs the estimator on the server: rooms only become labor and material line
      items in `quote_form_controller.js#populateLineItems`, and the server just recalculates
      totals. Record which token made each change. Open: allow deletes and quote acceptance?
      Suggest not in v1, since they destroy records or create a job and order (see R10).
- [ ] **P8.4** — MCP server on the official Ruby SDK (`mcp` gem), over Streamable HTTP inside
      the Rails app and authenticated with the same tokens. Each tool calls the same code as its
      P8.2/P8.3 endpoint, not the API over HTTP. Name and describe tools in trade terms
      (PRODUCT.md → "Speak the trade"). Add OAuth only if a hosted agent needs it.

## Phase 9 — Measurements and Work Orders

Save site measurements (flooring, drywall, subfloor) on a lead, fill a quote in from one, then send
installers price-free work orders. Planned 2026-12-24; the design is in CLAUDE.md → "Planned:
Measurements and Work Orders (Phase 9)". One branch + PR per item, off `origin/main`, in this
order. Starts after the lead page Next step PR (#160) merges, since both change the same files.

- [ ] **P9.1** — Fix R4 (row indexes from `Date.now()`) in the quote and order form controllers.
      Filling in several rows at once would hit it constantly.
- [ ] **P9.2** — Measurements: the two tables, `users.name`, model, policy, controller (nested under
      leads, `shallow: true`), phone-first form (+ Flooring / + Drywall / + Subfloor; a new row copies
      the last row's materials), show page, "Measurements" card on the lead page, seeds.
- [ ] **P9.3** — Fill a quote from a measurement: `quotes.measurement_id`, the dropdown (asks before
      replacing filled-in rows), "Create quote" on the measurement page, and the lead's Next step
      leading with "New measurement" until one exists.
- [ ] **P9.4** — Installer role: rewrite every policy and scope to name its allowed roles, add
      `installer: 4`, send installers from the dashboard to their work orders, trim their sidebar.
      Add an installer case for every existing controller. Ship R5 (documents readable signed-out)
      first.
- [ ] **P9.5** — Work orders: create on a job (admin/project manager), items copied without prices,
      Send / Send again by email link, "My work orders" for installers. Real delivery needs R6's
      SMTP setup.

Not included: price list, waste %, framing, feet-and-inches entry, PDF work orders, installer photos
or sign-off, measurements taken on a job.

## Needs a product decision

- [ ] **Top-level Quotes / Orders pages?** Both are only listed nested under a Lead/Job, so
      there's nothing to put Ransack + Pagy on yet.
- [ ] **Lead + Customer creation on one form** — the original intent, never built
      (`leads/_form.html.erb` only selects an existing customer). Build it or drop it, then
      update CLAUDE.md's UX notes to match.
- [ ] **Customer show "Lifetime Value" / "Outstanding" tiles** always render "—"
      (`customers/show.html.erb`). Compute them (from which orders and statuses?) or remove them.
- [ ] **`tax_rate` input format** — "0.13 for 13%" confuses people. Accepting "13" needs a
      `before_validation` normalization and touches Quote's and Order's show pages.
- [ ] **Customer index status filter** — no way to filter by Active/Inactive today.

## Smaller follow-ups

- [ ] Firefox lacks CSS anchor positioning, so `shared/_row_actions`' popover centers in the
      viewport instead of tethering to its button (daisyUI's documented fallback). Needs a
      manual look in a real Firefox; can't be verified headless.
- [ ] Document image thumbnails use the original blob, not a resized variant, because libvips
      isn't installed in every dev environment. Switch to a variant once it is.
- [ ] Dark theme (`jobdeck-dark`). The token structure supports it as a drop-in.

## Parked

- **Delete / deactivate a user** — deferred (YAGNI). `User` has no `deactivated_at`/status
  concept. Reopen when someone actually leaves the company.
- **SSO** — postponed 2026-10-18 until a second business runs Jobdeck or a partner asks for their
  own IdP. Design is in CLAUDE.md → "Role-based Authorization" → "Rollout order": OmniAuth,
  an `Identity` join model (`user_id`/`provider`/`uid`), Google Workspace → Microsoft Entra ID
  → generic SAML 2.0, JIT provisioning as `viewer`, optional "SSO only" mode.
