---
name: Jobdeck
description: Plainspoken job tracking for a flooring and tile installer, from first call to final invoice.
colors:
  job-blue: "#0369A1"
  job-blue-content: "#FFFFFF"
  slate-steel: "#334155"
  slate-steel-content: "#FFFFFF"
  deep-harbor: "#075985"
  night-navy: "#0F172A"
  rail-mist: "#CBD5E1"
  clipboard-white: "#FFFFFF"
  site-canvas: "#F8FAFC"
  chalk-line: "#E2E8F0"
  ink: "#0F172A"
  status-info: "#1D4ED8"
  status-success: "#15803D"
  status-warning: "#B45309"
  status-error: "#B91C1C"
typography:
  headline:
    fontFamily: "Public Sans, ui-sans-serif, system-ui, -apple-system, Segoe UI, Roboto, sans-serif"
    fontSize: "1.25rem"
    fontWeight: 600
    lineHeight: "1.75rem"
  figure:
    fontFamily: "Public Sans, ui-sans-serif, system-ui, -apple-system, Segoe UI, Roboto, sans-serif"
    fontSize: "1.5rem"
    fontWeight: 800
    lineHeight: "2rem"
  title:
    fontFamily: "Public Sans, ui-sans-serif, system-ui, -apple-system, Segoe UI, Roboto, sans-serif"
    fontSize: "0.875rem"
    fontWeight: 600
    lineHeight: "1.25rem"
  body:
    fontFamily: "Public Sans, ui-sans-serif, system-ui, -apple-system, Segoe UI, Roboto, sans-serif"
    fontSize: "0.875rem"
    fontWeight: 400
    lineHeight: "1.25rem"
  label:
    fontFamily: "Public Sans, ui-sans-serif, system-ui, -apple-system, Segoe UI, Roboto, sans-serif"
    fontSize: "0.75rem"
    fontWeight: 600
    lineHeight: "1rem"
    letterSpacing: "0.025em"
  caption:
    fontFamily: "Public Sans, ui-sans-serif, system-ui, -apple-system, Segoe UI, Roboto, sans-serif"
    fontSize: "0.75rem"
    fontWeight: 400
    lineHeight: "1rem"
rounded:
  tile: "0.25rem"
  field: "0.375rem"
  box: "0.5rem"
spacing:
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "24px"
  2xl: "32px"
  3xl: "48px"
components:
  button-primary:
    backgroundColor: "{colors.job-blue}"
    textColor: "{colors.job-blue-content}"
    rounded: "{rounded.field}"
    padding: "0 16px"
    height: "44px"
    typography: "{typography.title}"
  button-secondary:
    backgroundColor: "{colors.slate-steel}"
    textColor: "{colors.slate-steel-content}"
    rounded: "{rounded.field}"
    padding: "0 16px"
    height: "44px"
  button-ghost:
    textColor: "{colors.ink}"
    rounded: "{rounded.field}"
    padding: "0 16px"
    height: "44px"
  input:
    backgroundColor: "{colors.clipboard-white}"
    textColor: "{colors.ink}"
    rounded: "{rounded.field}"
    padding: "0 12px"
    height: "40px"
    typography: "{typography.body}"
  card:
    backgroundColor: "{colors.clipboard-white}"
    rounded: "{rounded.box}"
    padding: "24px"
  badge-status:
    rounded: "{rounded.field}"
    height: "24px"
    typography: "{typography.body}"
  nav-rail:
    backgroundColor: "{colors.night-navy}"
    textColor: "{colors.rail-mist}"
    width: "224px"
  nav-link-active:
    textColor: "{colors.job-blue-content}"
    rounded: "{rounded.field}"
    padding: "8px 12px"
  popover:
    backgroundColor: "{colors.clipboard-white}"
    rounded: "{rounded.box}"
---

# Design System: Jobdeck

## Overview

**Creative North Star: "The Site Clipboard"**

Jobdeck should feel like the clipboard a good site lead carries: sturdy, plainspoken, and
trusted. Everything is in its place and nothing is decorative, so a project manager can read it
at a glance, whether at the office desk or in a half-finished kitchen with a phone in one hand.
The system is a single daisyUI theme, `jobdeck`, on Tailwind v4. Every color a view uses is a
semantic token, never a raw value, so a future dark theme can drop in without touching views.

The look is a dark navy rail holding white pages on a cool off-white canvas. One blue marks
"the thing to do next." Status is the only other place color appears, through soft tinted badges.
Density is office-software compact (14px body text, 12px labels), but every control keeps a
44px tap height, so the compactness never costs the person on site.

It is deliberately flat. Depth comes from tone (canvas → white surface → navy rail) and 1px
hairline borders. Only things that float above the page cast a shadow.

**Key Characteristics:**
- Navy rail, white pages, off-white canvas: three tones carry the whole structure.
- One blue action color; status colors appear only as soft badges and alerts.
- Public Sans throughout, self-hosted so the app works offline on site.
- Flat surfaces with 1px hairlines; shadow only on floating layers.
- 44px minimum touch target on every button and menu item, including small ones.
- Small uppercase labels over plain values for anything read like a form or record.

## Colors

A cool slate-and-navy base with one confident blue for action and four dark, AA-safe status
colors.

### Primary
- **Job Blue** (`job-blue`): primary actions and CTAs (New Lead, Save, Accept Quote), the focus
  ring on every control, the active nav item's tint, and the logo tiles. White text on it
  measures 5.93:1.

### Secondary
- **Slate Steel** (`slate-steel`): secondary buttons where a second action needs real weight
  without competing with Job Blue. Currently used only by the estimation tool's "Calculate"
  button on the Quote form.

### Tertiary
- **Deep Harbor** (`deep-harbor`): defined as the theme's `accent`, intended for hover/active on primary. **No view uses it today.** Button hover
  comes from daisyUI darkening the button's own color by 7% black. Treat it as reserved.

### Neutral
- **Night Navy** (`night-navy`): the sidebar rail (`neutral`). Its text is **Rail Mist**
  (`rail-mist`), with inactive links at 70% opacity.
- **Clipboard White** (`clipboard-white`, `base-100`): cards, tables, inputs, menus, the mobile
  top bar.
- **Site Canvas** (`site-canvas`, `base-200`): the app background behind every page, and the
  auth screens.
- **Chalk Line** (`chalk-line`, `base-300`): 1px hairline borders and dividers: card headers,
  table edges, editor row separators, stat groups.
- **Ink** (`ink`, `base-content`): all body text. Muted text is Ink at 70% opacity, never a
  separate gray.

### Status
Each status enum maps to a variant through `ApplicationHelper::STATUS_VARIANTS`:
- **Info Blue** (`status-info`): contacted, sent, completed, confirmed.
- **Field Green** (`status-success`): converted, accepted, active, paid.
- **Caution Amber** (`status-warning`): quoted, expired, on hold, invoiced.
- **Stop Red** (`status-error`): lost, rejected, cancelled, archived; also form errors, the
  required-field asterisk, and destructive menu items. Darkened from `#DC2626` because the
  lighter red failed WCAG AA on soft badges (4.27:1).
- Neutral states (new, draft, inactive) use the plain neutral badge.

### Named Rules
**The Token-Only Rule.** Views use daisyUI semantic classes (`bg-base-200`, `text-primary`,
`badge-success`), never hex values or Tailwind's default scales (`gray-*`, `amber-*`). The
only exceptions are files outside the Tailwind pipeline (the mailer layout and the PWA
manifest), which hardcode the hex values and must be updated by hand.

**The One Blue Rule.** Job Blue means "act here." A screen has one primary button; other
actions are ghost or secondary buttons, or live in the row kebab menu.

**The Status Is Soft Rule.** Status color appears only as a soft-tinted badge or alert (8% tint
background, full-strength text), never as a solid fill or colored row.

## Typography

**Display Font:** none; there is no display tier.
**Body Font:** Public Sans (variable, 100–900, self-hosted from the official USWDS release), with
`ui-sans-serif, system-ui` fallback.

**Why Public Sans (chosen 2026-12, replacing Inter):** Inter is the most common UI face on the web,
so it made Jobdeck look like every other web app. Public Sans is the US government design system's
face: plain and trustworthy, like a clipboard, with near-identical metrics to Inter, so layouts
didn't move. It also has tabular figures with an ordinary zero for money columns.

**Runner-up: Atkinson Hyperlegible Next.** The Braille Institute's face, the most legible of the
candidates at small sizes (I/l/1, O/0 and rn/m can't be mistaken), which suits a phone read in
sunlight on site. It lost on two points: its tabular figures use a slashed zero, so every
lined-up price, count and date would read "$24,ØØØ.ØØ", and it runs slightly wider than Inter.
Revisit it first if legibility on site becomes the bigger concern. Also compared: Overpass
(road-sign lettering, a little mechanical at 12–14px) and Source Sans 3 (smaller at the same size).

**Character:** One workhorse sans at small sizes. Hierarchy comes from weight and the uppercase
label style, not from big type. It reads like a well-kept form.

### Hierarchy
- **Headline** (600, 1.25rem / 1.75rem): the single H1 per page in `shared/_page_header`.
- **Figure** (800, 1.5rem / 2rem): stat values on show pages (`shared/_stats`).
- **Title** (600, 0.875rem / 1.25rem): card headings and form section legends. Form legends
  are uppercase with wide tracking.
- **Body** (400, 0.875rem / 1.25rem): table cells, values, notes, buttons.
- **Label** (600, 0.75rem, uppercase, 0.025em tracking, Ink at 70%): detail-list terms, table
  column headers in the room/line-item editors, field captions on record views.
- **Caption** (400, 0.75rem, Ink at 70%): form hints, the "Fields marked * are required" note,
  breadcrumbs, the signed-in email in the rail.

### Named Rules
**The No Shouting Rule.** Nothing is larger than the page headline except a stat figure. Emphasis
comes from weight (600) and placement, not from size.

**The Label-Over-Value Rule.** Read-only records show a small uppercase label above a plain body
value (`shared/_detail_list`). An empty value shows an em dash (—), never a blank.

## Layout

- **App shell:** a 224px navy rail on the left, permanently open from the `lg` breakpoint
  (1024px). Below `lg` it becomes an overlay drawer, opened from a hamburger in a white top bar.
  It is one piece of markup, not two copies. Only `<main>` scrolls; the rail stays pinned full
  height.
- **Page padding:** 16px on phones, 32px from `sm` (640px) up.
- **Page header:** optional breadcrumb, then the H1 with its action buttons right-aligned on the
  same row, and 24px below before content. The H1 can carry a muted aside after the title in
  regular weight (the dashboard's "Today" plus its date); it never gets its own line.
- **Forms:** centered in a 672px column (`max-w-2xl`), or 768px (`max-w-3xl`) for the wide
  Quote/Order editors, with fields stacked at 16px gaps.
- **Record views:** detail lists in two columns from `sm`, single column below, with 48px between
  columns and 16px between rows.
- **Editor rows:** the room and line-item editors use a 12-column grid at `sm` and above, and
  stack into labeled single-column cards on phones.
- **Rhythm:** 8, 12 and 16px gaps inside components; 24px around sections.
- **Verified widths:** 375, 768, 1024 and 1440px.

## Elevation & Depth

Flat by default. Depth comes from three tones (Site Canvas → Clipboard White → Night Navy) and
1px Chalk Line borders. daisyUI's `--depth` is 0 and `--noise` is 0, so buttons and inputs have
no bevel, gradient, or inner shadow.

### Shadow Vocabulary
- **Float** (`box-shadow: 0 1px 3px 0 rgb(0 0 0 / 0.1), 0 1px 2px -1px rgb(0 0 0 / 0.1)`,
  Tailwind's `shadow`): flash toasts and popovers (the row-actions menu, the dashboard's
  reschedule popover). Nothing else.

### Named Rules
**The Only-Floats-Cast-Shadows Rule.** A shadow means "this is above the page and will go away"
(a toast, a popover). Cards, tables, the rail and the top bar never get one; they separate by
tone and hairline.

## Shapes

Gently rounded and consistent. Controls (buttons, inputs, selects, badges) use a 6px radius.
Containers (cards, alerts, menus) use 8px. The only smaller radius is the 4px corner on the
logo's four tiles. Every border is 1px. There are no pills, circles (other than icon dots), or
cut corners.

The logo is a 2×2 grid of small tiles: two full-strength Job Blue, two at 50%, set on the
diagonal. It is the system's one bit of trade identity.

## Components

### Buttons
Sturdy and plain: large enough for a gloved thumb, with no ornament.
- **Shape:** gently rounded (6px), 1px border in the button's own color.
- **Size:** 44px minimum height on every size, including `btn-sm`. Small buttons keep their
  smaller padding and type, not a smaller tap target.
- **Primary:** Job Blue with white text, 16px horizontal padding, 14px semibold. Built through
  the `btn` helper.
- **Hover:** the button's own color darkened by 7% black (daisyUI default), on hover-capable
  devices only.
- **Focus:** 2px Job Blue outline at a 2px offset on every focusable control.
- **Ghost:** no fill or border until hovered. Used for secondary page actions, empty-state CTAs,
  icon buttons, and the rail's Sign out.
- **Secondary:** Slate Steel with white text, for a heavy second action (rare).
- **Icon-only:** square ghost buttons with a 16–20px stroke icon and an `aria-label`.

### Status badges
- **Style:** soft variant: 8% tint of the status color over white, full-strength status color
  text, a 10% tint border, 6px radius, never wrapping.
- **Mapping:** one central status → variant map; views call `status_badge(record)`, never pick
  a color themselves.

### Cards / Containers
- **Corner style:** 8px.
- **Background:** Clipboard White on Site Canvas.
- **Shadow strategy:** none (see Elevation).
- **Border:** 1px Chalk Line. A titled card has a header strip (24px × 8px padding, a fixed
  60px minimum height, 14px semibold title, optional actions on the right) above a 1px divider.
  An optional count sits after the title in regular weight, Ink at 70%. The height is the same
  with or without an action, so side-by-side cards line up. In a narrow card the action wraps
  below the title as a unit; neither the title-plus-count nor the action ever breaks mid-line.
- **Internal padding:** 24px, or unpadded when the card wraps a full-bleed table.

### Tables
- One shared partial for every table. Rows are zebra-striped: every even row is a 6% mix of
  Ink into white, deliberately not the canvas color, so stripes read as part of the table.
- Each row's actions sit in a centered kebab (⋮) button that opens a popover menu (Edit, then
  Delete in Stop Red). Totals go in a real `<tfoot>`.
- A table can drop secondary columns below `sm` (a per-column `class:` on `shared/_table`, matched
  on the row's cells) so the column a page exists for stays on screen. The Jobs index keeps
  Title, Ends and the row menu on a phone; the Leads index, when it arrives from a dashboard
  follow-up card, keeps Title, Follow-up (lateness badge stacked over a call button) and the
  row menu, down to 360px.

### Popovers
A small floating layer tied to the button that opened it, for a short task that needs neither a
new page nor a modal.
- **Style:** Clipboard White, 8px radius, 1px Chalk Line border, the Float shadow. A menu (the
  row-actions kebab) is 144px wide with 4px padding and 44px items; a form (the dashboard's
  reschedule) is 256px wide with 16px padding.
- **Behavior:** the browser's Popover API, no JavaScript: light-dismiss on an outside tap or
  Escape. Anchored under its trigger with CSS anchor positioning and aligned to the trigger's
  end when the trigger sits at a row's right edge, so it stays on a 375px screen. Firefox has no
  anchor positioning and centers it in the viewport instead.
- **Motion:** fades in and grows from 95% over 0.2s (daisyUI's standard ease); off under
  reduced motion.

### Preview lists (dashboard)
- Short previews inside a narrow card (the dashboard's 5-row cards) are lists, not tables
  (`dashboard/_preview_row`): a squeezed 3–4 column table pushed the money column off-card.
- Each row is one link, at least 44px tall: a medium-weight title (up to two lines, so similar
  titles stay distinguishable) over a muted customer line, with the value right-aligned in
  tabular figures (a date, or a total with its status badge).
- Rows are separated by 1px Chalk Line dividers rather than zebra stripes. Hover adds a 4% Ink
  wash; focus is the 2px Job Blue outline, inset.
- A follow-up row adds a tap-to-call ghost icon button (Job Blue phone stroke icon, a true 44px
  square, `aria-label` naming the customer and number) beside the row link, never inside it,
  with an 8px gap between the two hit areas.
- For anyone who can edit leads, a follow-up row also gets a reschedule button (same 44px ghost
  square, calendar stroke icon, 8px after the call button). It opens a popover (the Float
  shadow) with one "Next follow-up" date field, defaulting to tomorrow, and a Reschedule button.
  Saving drops the row from its card in place, updates the card's count, and shows the empty
  state when the last row goes.
- In a narrow row the value stacks under the title (a total and its badge side by side) instead
  of sitting on the right. The switch is a container query on the row at 28rem, not a viewport
  breakpoint: a half-width card on a 1024px laptop is as narrow as a phone.
- Lateness reads as a soft badge: Caution Amber "N days late" for a follow-up, Stop Red "N days
  overdue" for an unpaid invoice.

### Dashboard
A today-sheet, not a metrics page, titled "Today" with the date beside it in muted weight (the
nav item keeps "Dashboard"). Cards run in the order the day does: Due Today and Overdue
follow-ups side by side (split so stale leads can't push today's calls out of the 5-row
preview), Active Jobs full width (site address first), then Waiting on Payment and Not Yet
Billed. There is no stat strip: each card header carries its own count, and the money cards
their dollar total beside its "View all". Every "View all" opens the list already filtered to that card's rows, in the card's order
(Active Jobs lands most urgent first, with an Ends column carrying the same "days over" badge).
Empty states say how a row gets onto the card. "New Lead" is the page's one primary button.
Every value on the right of a row is labeled ("Ends Oct 30", "Started Sep 24", "Due Nov 3"),
never a bare date. Money rows are titled by job, with "Customer · ORD-…" beneath; header totals
read "$X owed" / "$X to bill" at title size and are left off an empty card. A job past its end
date gets a soft Caution Amber "N days over" badge, and Active Jobs sorts by urgency (running
over first, then nearest end date) so that job is never cut from the 5-row preview.

**The Today-Sheet Rule.** The dashboard is titled Today with the date and reads in the order the
day runs: follow-ups due today, overdue follow-ups, active jobs, money waiting on payment, work
not yet billed. No stat strip; each card header carries its own count or labeled total, every
right-hand value is labeled, and every View all opens the list pre-filtered to that card.

### Lead page
A record that answers "where is this lead and what do I do now" before anything else. One summary
card on top, then two columns from `lg`: the work (Quotes, then Activity) on the left, reference
(Customer, Details, Documents) in a 22.5rem right column; one column below `lg`, work first. The
customer's name sits muted in the H1.
- **Stage track:** New → Contacted → Quoted → Converted, or Lost as the last step, as an ordered
  list with `aria-current="step"`. The current step is a 12px dot plus its status badge, so a stage
  reads in its status color; the dot is Job Blue while the lead is open and neutral once it's
  lost. Passed steps are muted ticks joined by a darker hairline; later steps are hollow rings. A
  lost lead ticks only the steps its record proves (any quote means it reached Quoted). On a phone
  only the current and next steps keep their labels.
- **Next step:** a heading and one muted sentence about what to do now, with at most one Job Blue
  button on the right. It reads the record before the status, since nothing moves the status when
  a quote is drafted or sent. The first match wins: lost ("Closed as lost", no button); a job ("Job
  started", or the job's own status, with Open job); a draft quote ("Finish the quote", Open
  QUO-…); a sent quote ("Waiting on" the customer, naming the quote, its total and when it went
  out, with Open QUO-…, or Call once the follow-up is due or late); quotes but none open (New
  quote); new (Call); otherwise "Measure and quote" (New quote). An open lead whose follow-up is
  due or late leads the sentence with it in medium weight ("Follow-up 8 days late."). Every button
  is an icon + label; secondary ones are ghost buttons with a Job Blue icon and a dark label. On a
  phone the primary goes full width. Reschedule opens the dashboard's popover and re-renders the
  card in place.
- **Read-only users:** someone who can't take the step (a viewer; sales on a job) gets a report:
  where things stand and who it's waiting on ("Mia R. is due to follow up."), no instruction and
  no Job Blue fill. The record's link stays as a ghost button; Call and Reschedule don't show.
- **Fact strip:** Follow-up, Estimated value, Source, Assigned to, in hairline-divided cells (four
  across from `lg`, 2×2 below). Follow-up reads as a relative day ("Today" in medium weight, "Dec 1"
  plus a Caution Amber "N days late" badge), and "Not needed" once the lead is closed.
- **Quotes** use the preview-row list: number over "Issued Dec 3 · 183 sq ft", status badge and
  total on the right.
- **Compact Activity and Documents:** a one-row note box that grows as you type (Author and
  Pinned appear once it has focus or text), and the upload form folded behind a ghost "Add
  file". Both submit with ghost buttons, so the Next step stays the page's only Job Blue fill.

**The Next-Step Rule.** A record page with a lifecycle puts its stage and its one next action
above every other section, and that action is the page's only Job Blue fill. The action is worked
out from what the record holds, not its status field alone, and someone who can't take it sees a
report with no fill.

### Quote and Order pages
The lead page's pattern on the two money records: the summary card (`shared/_record_summary`:
stage track, Next step, fact strip), then the work on the left and reference in a 22.5rem right
column. They split into two columns from `xl`, not `lg`, because a priced table needs more width
than a list.
- **Stage tracks:** Draft → Sent → Accepted for a quote (Rejected or Expired as the last step);
  Draft → Confirmed → Invoiced → Paid for an order (Cancelled as the last step). A record that
  ended badly has a neutral dot.
- **Next step, one tap:** the button changes the status itself (Mark as sent, Accept Quote, Confirm
  order, Mark invoiced, Mark paid) instead of opening the form. An unpriced draft gets Add line
  items. A quote past its valid-until date, and an overdue invoice, lead with Call and keep the
  status change as the ghost button beside it. A quote whose lead already has a job never offers
  Accept. The sentence says what to do; amounts stay in the fact strip, not repeated.
- **Fact strips:** Total, Area, Issued, Valid until (Caution Amber "N days past"); Total, Issued,
  Due (Stop Red "N days overdue"), Job status.
- **Line items** (`shared/_line_items_card`): description over its type, quantity, unit price and
  total, right-aligned in tabular figures, then Subtotal, Tax (with the rate) and Total in the
  `<tfoot>`, so the rows visibly add up. On a phone, quantity × price moves under the description
  and only Total stays as a column.
- **Rooms** are a list in the quote's right column: name, area, and dimensions in feet.

### Orders list
Every order across jobs, in the rail after Jobs. Rows lead with the job, over "Customer · ORD-…". A
row of links above it switches view by what the money is doing (All, Not yet billed, Waiting on
payment, Overdue, Paid, Cancelled), each with its count; the current one is a soft Job Blue button
with `aria-current`. Any view but All states its total in words ("$8,499.86 owed, most overdue
first"). There's no New Order button: an order starts from its job. Below `md` a row keeps the job,
the total with its status or lateness badge beneath, and the row menu. One job's orders use the
same page without the job column or search.

### Inputs / Fields
- **Style:** white field, 1px border of Ink at 20%, 6px radius, 40px tall, 12px horizontal
  padding, 14px text.
- **Focus:** 2px Job Blue outline at a 2px offset.
- **Required:** a Stop Red asterisk after the label (hidden from screen readers) plus
  `aria-required`. Never the native `required` attribute, which would block the server's error
  summary.
- **Error:** a 12px Stop Red message under the field, linked by `aria-describedby`, and a
  focused, linked error summary at the top of the form.
- **Hint:** a 12px caption under the field in Ink at 70%.
- **Labels:** every control has an accessible name. Placeholders never stand in for a label.

### Navigation
- **Rail:** Night Navy, 224px wide: the logo and wordmark at the top, five links (Dashboard,
  Customers, Leads, Jobs, Orders) plus a sixth, Users, for admins only, and the signed-in email plus
  Sign out at the bottom above a faint divider.
- **Links:** 14px medium, 8px × 12px padding, 6px radius. Inactive links are Rail Mist at 70%;
  hover brightens the text and adds a 5% light wash. The active link gets a 15% Job Blue wash,
  full-white text, and `aria-current="page"`. A nested page (a Quote) lights up its
  parent section.
- **Mobile:** a white top bar with a hamburger and the wordmark; the rail slides in as an
  overlay with focus management and Escape to close. The hamburger opens on Enter/Space too.
- **Skip links:** "Skip to content" everywhere, and "Skip to navigation" from `lg` up, where the
  rail is permanent but comes after the page in the DOM. Both appear as a primary button only
  when focused.

### Flash toasts
Top-right, soft success or error alert with a dismiss button. Errors carry `role="alert"`; the
container is `aria-live="polite"`. Toasts are one of only two things that cast a shadow.

### Empty states
Centered, 40px of vertical padding: a medium-weight line saying what's missing, an optional
muted sentence, and an optional ghost-button CTA. Inside a table, it fills a full-width row.

### Estimation editor (signature)
The Quote form's room calculator. Each room is a row (name, length, width, live area in sq ft,
notes, remove) on a 12-column grid with uppercase column labels. It collapses on phones to
stacked, labeled fields separated by hairlines. Adding a row moves focus into it; removing one
moves focus to a neighbor. Line items below follow the same row pattern.

## Do's and Don'ts

### Do:
- **Do** use semantic daisyUI classes for every color (`bg-base-100`, `text-base-content/70`,
  `badge-warning`).
- **Do** keep one Job Blue primary button per screen; put other actions in ghost buttons or the
  row kebab menu.
- **Do** render status through `status_badge`, so every status has one color everywhere.
- **Do** keep every interactive element at a 44px minimum height.
- **Do** separate surfaces with tone and 1px Chalk Line borders.
- **Do** use the shared partials (`_page_header`, `_card`, `_table`, `_field`, `_detail_list`,
  `_empty_state`, `_row_actions`) instead of hand-rolling their markup.
- **Do** show an em dash (—) for empty values and money as formatted currency.
- **Do** check layouts at 375px; the on-site phone is a primary device.
- **Do** switch a row's layout on its container's width (@container), not the viewport, when the
  same row appears in full-width and half-width cards.
- **Do** give every focusable element, plain links included, the 2px Job Blue ring.

### Don't:
- **Don't** use raw hex or Tailwind default color scales in a view. Seeing `amber-*` or the old
  orange `#EA580C` means a regression.
- **Don't** add shadows to cards, tables, the rail, or the top bar; shadows are for toasts and
  popovers only.
- **Don't** use status colors for anything but status, errors, and destructive actions.
- **Don't** add web fonts or any external font request; Public Sans is self-hosted for offline use.
- **Don't** use the native `required` attribute on form fields.
- **Don't** size type above the page headline (1.25rem) except stat figures.
- **Don't** use placeholders as labels.
- **Don't** show a bare date or total without saying what it is (Ends, Started, Due, owed, to
  bill).
