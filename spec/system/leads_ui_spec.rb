require "rails_helper"

RSpec.describe "Leads UI (Step 9 restyle)", type: :system do
  # The row-actions popover, delete-confirm, and failed-submit-focus mechanics are already
  # browser-verified generically in spec/system/customers_ui_spec.rb (Step 8) - this spec
  # only covers what's actually different about Leads.

  it "opens the row-actions popover on click, same as Customers" do
    lead = create(:lead)
    visit leads_path

    find("button[aria-label='Actions for #{lead.title}']").click
    expect(page).to have_link("Edit", href: edit_lead_path(lead), visible: true)
  end

  it "navigates to the quote form via the New quote action" do
    lead = create(:lead)
    visit lead_path(lead)

    click_link "New quote", match: :first
    expect(page).to have_current_path(new_lead_quote_path(lead))
  end

  it "has no horizontal overflow on the show page (detail list + job + quotes cards) at 375px" do
    lead = create(:lead)
    create(:job, :from_lead, lead: lead, customer: lead.customer)
    create(:quote, lead: lead, customer: lead.customer)

    page.driver.browser.manage.window.resize_to(375, 900)
    visit lead_path(lead)

    expect(page).to have_content(lead.title)
    overflow = page.evaluate_script("document.documentElement.scrollWidth > document.documentElement.clientWidth")
    expect(overflow).to be false
  end

  # The summary card measures itself: <main> scrolls on its own, so an overflowing card never
  # shows up in the document-level width check above.
  it "keeps the lead summary inside a 375px screen with very long names" do
    customer = create(:customer, first_name: "Bartholomew-Alexandrina", last_name: "Wolfeschlegelsteinhausen")
    lead = create(:lead, customer: customer, status: :quoted, follow_up_date: Date.current - 2,
                         assigned_to: "Constantinopolitanischerdudelsackpfeifenmacher")
    create(:quote, lead: lead, status: :sent, issued_date: Date.current - 5)

    page.driver.browser.manage.window.resize_to(375, 900)
    visit lead_path(lead)

    expect(page).to have_content("Waiting on Bartholomew-Alexandrina Wolfeschlegelsteinhausen")
    card = find("##{ActionView::RecordIdentifier.dom_id(lead, :summary)}")
    expect(page.evaluate_script("arguments[0].scrollWidth <= arguments[0].clientWidth", card)).to be true
    call = card.find("a.btn-primary[href^='tel:']")
    expect(page.evaluate_script("arguments[0].getBoundingClientRect().right <= window.innerWidth", call)).to be true
  end

  it "on a 360px phone, keeps the follow-up column on screen when arriving from a dashboard follow-up card" do
    create(:lead, title: "Condo hallway carpet tile", follow_up_date: 30.days.ago.to_date, status: :contacted)
    create(:lead, title: "Whole-house engineered hardwood install", follow_up_date: 120.days.ago.to_date, status: :contacted)

    # 360px, not 375: the narrowest common Android width, where a few px of padding decide it.
    page.driver.browser.manage.window.resize_to(360, 812)
    visit leads_path(q: { follow_up_date_lt: Date.current.iso8601, status_not_in: Lead.statuses.values_at("converted", "lost") })

    late = find("td", text: "30 days late")
    call = late.find("a[href^='tel:']")
    expect(page.evaluate_script("arguments[0].getBoundingClientRect().right <= window.innerWidth", call)).to be true
    size = page.evaluate_script("(() => { const r = arguments[0].getBoundingClientRect(); return [r.width, r.height]; })()", call)
    expect(size).to all(be >= 44)
    scrolls = page.evaluate_script("[...document.querySelectorAll('#main .overflow-x-auto')].some((el) => el.scrollWidth > el.clientWidth + 1)")
    expect(scrolls).to be false
  end
end
