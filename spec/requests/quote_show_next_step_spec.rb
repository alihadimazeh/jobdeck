require "rails_helper"

# The quote page's summary card (quotes/_summary): the stage track, a Next step read from the lead
# before the quote's own status, and mark_sent.
RSpec.describe "Quote show: stage track and Next step", type: :request do
  let(:customer) { create(:customer, first_name: "Tom", last_name: "Kowalski", phone: "613-555-8842") }
  let(:lead)     { create(:lead, customer: customer, assigned_to: "Mia R.") }

  def quote_with(**attrs) = create(:quote, :with_line_items, lead: lead, customer: customer, **attrs)

  def summary_of(quote)
    get quote_path(quote)
    expect(response).to have_http_status(:ok)
    Nokogiri::HTML(response.body).at_css("##{ActionView::RecordIdentifier.dom_id(quote, :summary)}")
  end

  def primary(card) = card.css(".btn-primary").map { _1.text.strip }

  it "sends an unpriced draft to its line items" do
    quote = create(:quote, lead: lead, customer: customer, status: :draft)
    card = summary_of(quote)

    expect(card.text).to include("Price the quote")
    expect(primary(card)).to eq([ "Add line items" ])
    expect(card.at_css(".btn-primary")["href"]).to eq(edit_quote_path(quote))
  end

  it "marks a priced draft as sent, with Accept as the second choice" do
    card = summary_of(quote_with(status: :draft))

    expect(card.at_css("[aria-current='step']").text).to include("Draft")
    expect(primary(card)).to eq([ "Mark as sent" ])
    expect(card.css(".btn-ghost").map { _1.text.strip }).to eq([ "Accept Quote" ])
  end

  it "accepts a sent quote once the customer says yes" do
    card = summary_of(quote_with(status: :sent, issued_date: Date.current, valid_until: Date.current))

    expect(card.text).to include("Waiting on Tom Kowalski")
    expect(card.text).not_to include("past")
    expect(primary(card)).to eq([ "Accept Quote" ])
  end

  it "calls the customer first when the price has run past its valid-until date" do
    card = summary_of(quote_with(status: :sent, valid_until: Date.current - 9))

    expect(card.text).to include("Check the price still holds")
    expect(card.text).to include("9 days past")
    expect(primary(card)).to eq([ "Call Tom" ])
    expect(card.text).to include("Accept Quote")
  end

  it "still offers Accept as the primary step when there's no number to dial" do
    customer.update!(phone: "none")
    card = summary_of(quote_with(status: :sent, valid_until: Date.current - 9))

    expect(primary(card)).to eq([ "Accept Quote" ])
  end

  it "opens the job from the accepted quote, and doesn't offer Accept on the lead's others" do
    accepted = quote_with(status: :sent)
    other = quote_with(status: :sent)
    accepted.update!(status: :accepted)

    expect(primary(summary_of(accepted))).to eq([ "Open job" ])

    card = summary_of(other)
    expect(card.text).to include("This lead already has a job")
    expect(card.text).not_to include("Accept Quote")
    expect(card.at_css(".btn-primary")["href"]).to eq(job_path(lead.reload.job))
  end

  it "points an expired quote at the newer open one, or at a new quote" do
    expired = quote_with(status: :expired)
    expect(primary(summary_of(expired))).to eq([ "New quote" ])

    newer = quote_with(status: :sent)
    expect(summary_of(expired).at_css(".btn-primary")["href"]).to eq(quote_path(newer))
  end

  it "has nothing to do on a turned-down quote whose lead is lost" do
    lead.update!(status: :lost)
    card = summary_of(quote_with(status: :rejected))

    expect(card.text).to include("Quote turned down")
    expect(card.at_css(".btn")).to be_nil
    expect(card.at_css("[aria-current='step'] .bg-primary")).to be_nil
  end

  it "reports to a viewer, with no buttons to press" do
    sign_in_as(create(:user, :viewer))
    card = summary_of(quote_with(status: :sent))

    expect(card.text).to include("Mia R. is due to follow up.")
    expect(card.at_css(".btn")).to be_nil
  end

  it "lists the lead's other quotes" do
    quote = quote_with(status: :sent)
    older = quote_with(status: :expired)
    get quote_path(quote)

    expect(response.body).to include("Other quotes for this lead")
    expect(response.body).to include(older.quote_number)
  end

  describe "PATCH /quotes/:id/mark_sent" do
    it "marks a draft as sent and dates it today" do
      quote = quote_with(status: :draft, issued_date: nil)
      patch mark_sent_quote_path(quote)

      expect(response).to redirect_to(quote_path(quote))
      expect(quote.reload).to have_attributes(status: "sent", issued_date: Date.current)
    end

    it "keeps a date that's already set" do
      quote = quote_with(status: :draft, issued_date: Date.current - 3)
      patch mark_sent_quote_path(quote)

      expect(quote.reload.issued_date).to eq(Date.current - 3)
    end

    it "doesn't pull an accepted quote back to sent from a stale page" do
      quote = quote_with(status: :sent)
      quote.update!(status: :accepted)
      patch mark_sent_quote_path(quote)

      expect(flash[:alert]).to eq("This quote is already accepted.")
      expect(quote.reload).to be_accepted_status
    end
  end
end
