require "rails_helper"

# The lead page's summary card (leads/_summary): a stage track, a Next step that follows the
# lead's status with one primary button at most, and the follow-up fact.
RSpec.describe "Lead show: stage track and Next step", type: :request do
  let(:customer) { create(:customer, first_name: "Hannah", last_name: "Lee", phone: "613-555-5034") }

  def summary
    Nokogiri::HTML(response.body).at_css("##{ActionView::RecordIdentifier.dom_id(lead, :summary)}")
  end

  # The Next step's own primary button, not the Reschedule popover's submit.
  def primary_buttons
    summary.css(".btn-primary").reject { |node| node.ancestors("[popover]").any? }
  end

  context "when the lead is new" do
    let(:lead) { create(:lead, customer: customer, status: :new, follow_up_date: Date.current - 3) }

    it "makes calling the customer the primary action and shows how late the follow-up is" do
      get lead_path(lead)

      expect(summary.at_css("[aria-current='step']").text).to include("New")
      expect(summary.text).to include("Make first contact")
      expect(primary_buttons.size).to eq(1)
      expect(primary_buttons.first["href"]).to eq("tel:6135555034")
      expect(primary_buttons.first.text).to include("Call Hannah")
      expect(summary.at_css("a[href='#{new_lead_quote_path(lead)}']")).to be_present
      expect(summary.text).to include("3 days late")
      expect(summary.at_css("button[popovertarget='reschedule-#{ActionView::RecordIdentifier.dom_id(lead)}']")).to be_present
    end
  end

  context "when the lead is contacted" do
    let(:lead) { create(:lead, customer: customer, status: :contacted, follow_up_date: Date.current) }

    it "makes Create quote the primary action and the call a secondary one" do
      get lead_path(lead)

      expect(primary_buttons.size).to eq(1)
      expect(primary_buttons.first["href"]).to eq(new_lead_quote_path(lead))
      expect(summary.at_css("a.btn-ghost[href='tel:6135555034']")).to be_present
      expect(summary.css("dd").first.text).to include("Today")
    end
  end

  context "when the lead is quoted" do
    let(:lead) { create(:lead, customer: customer, status: :quoted) }

    it "points at the latest open quote" do
      create(:quote, lead: lead, status: :expired, created_at: 2.weeks.ago)
      open_quote = create(:quote, lead: lead, status: :sent, issued_date: Date.current)

      get lead_path(lead)

      expect(summary.text).to include("Waiting on Hannah Lee")
      expect(summary.text).to include("sent today")
      expect(primary_buttons.size).to eq(1)
      expect(primary_buttons.first["href"]).to eq(quote_path(open_quote))
      expect(primary_buttons.first.text).to include("Open #{open_quote.quote_number}")
    end

    it "asks for a revised quote when none is still open" do
      create(:quote, lead: lead, status: :rejected)

      get lead_path(lead)

      expect(summary.text).to include("No open quote")
      expect(primary_buttons.first["href"]).to eq(new_lead_quote_path(lead))
    end
  end

  context "when the lead is converted" do
    let(:lead) { create(:lead, customer: customer, status: :converted, follow_up_date: Date.current - 10) }

    it "links to the job and drops the follow-up and reschedule" do
      job = create(:job, :from_lead, lead: lead, customer: customer)

      get lead_path(lead)

      expect(summary.text).to include("Job started")
      expect(primary_buttons.first["href"]).to eq(job_path(job))
      expect(summary.text).to include("Not needed")
      expect(summary.text).not_to include("days late")
      expect(summary.at_css("button[popovertarget]")).to be_nil
    end
  end

  context "when the lead is lost" do
    let(:lead) { create(:lead, customer: customer, status: :lost) }

    it "ends the track at Lost and offers no action" do
      get lead_path(lead)

      expect(summary.at_css("[aria-current='step']").text).to include("Lost")
      expect(summary.at_css("[aria-current='step'] .bg-primary")).to be_nil
      expect(summary.text).not_to include("Converted")
      expect(summary.text).to include("Closed as lost")
      expect(primary_buttons).to be_empty
    end

    it "ticks the steps a quote proves it reached" do
      create(:quote, lead: lead, status: :rejected)

      get lead_path(lead)

      expect(summary.text).to include("Quoted (done)")
    end
  end

  describe "the Activity and Documents cards" do
    let(:lead) { create(:lead, customer: customer) }

    it "keeps the Next step as the page's only filled Job Blue button" do
      get lead_path(lead)

      doc = Nokogiri::HTML(response.body)
      filled = doc.css("main .btn-primary").reject { |node| node.ancestors("[popover]").any? }
      expect(filled.size).to eq(1)
      expect(doc.at_css("details summary").text).to include("Add file")
      expect(doc.at_css("textarea[rows='1'][placeholder]")).to be_present
    end

    it "opens the note fields when a note fails validation, keeping what was typed" do
      post lead_activity_notes_path(lead), params: { activity_note: { body: "", author: "Mia R." } }

      expect(response).to have_http_status(:unprocessable_content)
      doc = Nokogiri::HTML(response.body)
      author = doc.at_css("input[name='activity_note[author]']")
      expect(author["value"]).to eq("Mia R.")
      expect(author.ancestors("div.hidden")).to be_empty
    end
  end
end
