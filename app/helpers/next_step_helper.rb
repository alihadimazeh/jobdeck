# Buttons and wording for the Next step on a record page (leads/_summary, quotes/_summary,
# orders/_summary, all drawn by shared/_record_summary). Every button is an icon + label, and a
# card has at most one primary: on a ghost button the icon is Job Blue beside a dark label, so the
# one filled button stands out.
module NextStepHelper
  # Stroke icon paths, 24x24.
  NEXT_STEP_ICONS = {
    phone: "M3 5a2 2 0 012-2h3.28a1 1 0 01.95.68l1.5 4.49a1 1 0 01-.5 1.21l-2.26 1.13a11.04 11.04 0 005.52 5.52l1.13-2.26a1 1 0 011.21-.5l4.49 1.5a1 1 0 01.68.95V19a2 2 0 01-2 2h-1C9.72 21 3 14.28 3 6V5z",
    plus: "M12 5v14M5 12h14",
    check: "M5 13l4 4L19 7",
    send: "M22 2L11 13M22 2l-7 20-4-9-9-4 20-7z",
    pencil: "M12 20h9M16.5 3.5a2.12 2.12 0 013 3L7 19l-4 1 1-4L16.5 3.5z",
    quote: "M9 12h6m-6 4h6m2 5H7a2 2 0 01-2-2V5a2 2 0 012-2h5.586a1 1 0 01.707.293l5.414 5.414a1 1 0 01.293.707V19a2 2 0 01-2 2z",
    job: "M9 5H7a2 2 0 00-2 2v12a2 2 0 002 2h10a2 2 0 002-2V7a2 2 0 00-2-2h-2M9 5a2 2 0 002 2h2a2 2 0 002-2M9 5a2 2 0 012-2h2a2 2 0 012 2m-3 7h3m-3 4h3m-6-3h.01M9 16h.01"
  }.freeze

  def next_step_icon(name)
    tag.svg(tag.path("stroke-linecap": "round", "stroke-linejoin": "round", d: NEXT_STEP_ICONS.fetch(name)),
            xmlns: "http://www.w3.org/2000/svg", class: "w-4 h-4 shrink-0", viewBox: "0 0 24 24", fill: "none",
            stroke: "currentColor", "stroke-width": 2, "aria-hidden": "true", focusable: "false")
  end

  def next_step_link(url, icon, label, primary: false, aria: nil)
    link_to next_step_label(icon, label, primary), url, class: next_step_class(primary), aria: aria
  end

  # A one-tap status change: a PATCH to one of the record's own actions.
  def next_step_button(url, icon, label, primary: false, confirm: nil)
    button_to url, method: :patch, class: next_step_class(primary), data: { turbo_submits_with: "Saving…" },
              form: { class: ("max-sm:w-full" if primary), data: { turbo_confirm: confirm }.compact } do
      next_step_label(icon, label, primary)
    end
  end

  # nil when there's no number to dial. A very long first name is cut short on the button; the
  # aria-label keeps all of it.
  def next_step_call(customer, primary: false)
    href = tel_href(customer.phone)
    return unless href

    next_step_link(href, :phone, tag.span("Call #{customer.first_name}", class: "min-w-0 max-w-48 truncate"),
                   primary: primary, aria: { label: "Call #{customer.full_name}, #{customer.phone}" })
  end

  # relative_day for the middle of a sentence: "sent today", "sent Dec 3".
  def relative_day_inline(date)
    relative_day(date).sub(/\A(Today|Tomorrow|Yesterday)\z/) { $1.downcase }
  end

  # An amount or a record number standing out from the muted sentence around it.
  def next_step_strong(text)
    tag.span(text, class: "font-medium text-base-content tabular-nums")
  end

  # "13%", "14.98%": no trailing zeros.
  def format_tax_rate(rate)
    number_to_percentage(rate.to_f * 100, precision: 2, strip_insignificant_zeros: true)
  end

  private

  def next_step_class(primary)
    "btn btn-sm max-w-full #{primary ? "btn-primary max-sm:w-full" : "btn-ghost"}"
  end

  def next_step_label(icon, label, primary)
    svg = next_step_icon(icon)
    safe_join([ (primary ? svg : tag.span(svg, class: "text-primary")), label ])
  end
end
