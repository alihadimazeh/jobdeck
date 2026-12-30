require "rails_helper"

# The order page's summary card (orders/_summary) and the one-tap billing steps (orders#advance).
RSpec.describe "Order show: stage track and Next step", type: :request do
  let(:customer) { create(:customer, first_name: "Sarah", last_name: "Mitchell", phone: "613-555-4411") }
  let(:job)      { create(:job, customer: customer) }

  def order_with(**attrs)
    create(:order, job: job, customer: customer, **attrs).tap { create(:line_item, order: _1) }
  end

  def summary_of(order)
    get order_path(order)
    expect(response).to have_http_status(:ok)
    Nokogiri::HTML(response.body).at_css("##{ActionView::RecordIdentifier.dom_id(order, :summary)}")
  end

  def primary(card) = card.css(".btn-primary").map { _1.text.strip }

  it "asks for line items before an empty draft can be confirmed" do
    expect(primary(summary_of(create(:order, job: job, customer: customer)))).to eq([ "Add line items" ])
  end

  it "offers the next billing step, one per status" do
    { draft: "Confirm order", confirmed: "Mark invoiced", invoiced: "Mark paid" }.each do |status, label|
      card = summary_of(order_with(status: status))
      expect(card.at_css("[aria-current='step']").text).to include(status.to_s.humanize)
      expect(primary(card)).to eq([ label ])
    end
  end

  it "says when the job is already finished but not invoiced" do
    job.update!(status: :completed)
    expect(summary_of(order_with(status: :confirmed)).text).to include("The job is finished.")
  end

  it "calls the customer about an overdue invoice, with Mark paid beside it" do
    card = summary_of(order_with(status: :invoiced, due_date: Date.current - 5))

    expect(card.text).to include("Payment 5 days overdue")
    expect(primary(card)).to eq([ "Call Sarah" ])
    expect(card.css(".btn-ghost").map { _1.text.strip }).to eq([ "Mark paid" ])
  end

  it "doesn't call an invoice due today overdue" do
    expect(summary_of(order_with(status: :invoiced, due_date: Date.current)).text).not_to include("overdue")
  end

  it "has nothing left to do once it's paid or cancelled" do
    %i[paid cancelled].each do |status|
      expect(summary_of(order_with(status: status, due_date: Date.current - 5)).at_css(".btn")).to be_nil
    end
    expect(response.body).not_to include("overdue")
  end

  it "keeps what was typed when a note fails validation" do
    order = order_with(status: :confirmed)
    post order_activity_notes_path(order), params: { activity_note: { body: "", author: "Mia R." } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(Nokogiri::HTML(response.body).at_css("input[name='activity_note[author]']")["value"]).to eq("Mia R.")
  end

  describe "PATCH /orders/:id/advance" do
    it "walks an order from draft to paid, dating the invoice" do
      order = order_with(status: :draft, issued_date: nil)
      %w[confirmed invoiced paid].each do |status|
        patch advance_order_path(order, to: status)
        expect(response).to redirect_to(order_path(order))
        expect(order.reload.status).to eq(status)
        expect(order.issued_date).to eq(status == "confirmed" ? nil : Date.current)
      end
    end

    it "keeps an invoice date that's already set" do
      order = order_with(status: :confirmed, issued_date: Date.current - 2)
      patch advance_order_path(order, to: "invoiced")
      expect(order.reload.issued_date).to eq(Date.current - 2)
    end

    it "refuses to skip, repeat or invent a step" do
      order = order_with(status: :confirmed)
      [ "paid", "confirmed", "cancelled", "nonsense", nil ].each do |to|
        patch advance_order_path(order, to: to)
        expect(flash[:alert]).to eq("This order is already confirmed.")
        expect(order.reload).to be_confirmed_status
      end
    end
  end
end
