require "rails_helper"

# The lead page's summary card (leads/_summary): a stage track, a Next step read from the lead's
# quotes and job before its status, with one primary button at most, and the follow-up fact.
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

    it "asks for a quote, not a revised one, when it has no quotes at all" do
      get lead_path(lead)

      expect(summary.text).to include("Measure and quote")
      expect(summary.text).not_to include("No open quote")
      expect(primary_buttons.first["href"]).to eq(new_lead_quote_path(lead))
    end

    it "points at the latest of several open quotes and says another is open" do
      create(:quote, lead: lead, status: :sent, issued_date: Date.current - 9, created_at: 9.days.ago)
      latest = create(:quote, lead: lead, status: :sent, issued_date: Date.current - 2)

      get lead_path(lead)

      expect(primary_buttons.first["href"]).to eq(quote_path(latest))
      expect(summary.text).to include("Another open quote is listed below.")
    end
  end

  # Nothing moves a lead along when its quote is drafted or sent, so the Next step reads the
  # quotes first and the status second.
  context "when a contacted lead's quote is still a draft" do
    let(:lead) { create(:lead, customer: customer, status: :contacted, follow_up_date: Date.current - 2) }

    it "says to finish and send the draft, not to measure again" do
      draft = create(:quote, lead: lead, status: :draft)

      get lead_path(lead)

      expect(summary.text).to include("Finish the quote")
      expect(summary.text).to include("Follow-up 2 days late.")
      expect(summary.text).to include("Finish it and send it to Hannah.")
      expect(summary.text).not_to include("Measure and quote")
      expect(primary_buttons.size).to eq(1)
      expect(primary_buttons.first["href"]).to eq(quote_path(draft))
      expect(primary_buttons.first.text).to include("Open #{draft.quote_number}")
    end
  end

  context "when a quoted lead's only open quote is a revision still in draft" do
    let(:lead) { create(:lead, customer: customer, status: :quoted) }

    it "puts finishing the revision ahead of waiting on the customer" do
      create(:quote, lead: lead, status: :expired, created_at: 2.weeks.ago)
      revision = create(:quote, lead: lead, status: :draft)

      get lead_path(lead)

      expect(summary.text).to include("Finish the quote")
      expect(summary.text).not_to include("Waiting on")
      expect(primary_buttons.first["href"]).to eq(quote_path(revision))
    end
  end

  context "when a contacted lead already has a sent quote" do
    let(:lead) { create(:lead, customer: customer, status: :contacted) }

    it "waits on the customer, as it would for a quoted lead" do
      sent = create(:quote, lead: lead, status: :sent, issued_date: Date.current - 3)

      get lead_path(lead)

      expect(summary.text).to include("Waiting on Hannah Lee")
      expect(summary.text).not_to include("Measure and quote")
      expect(primary_buttons.first["href"]).to eq(quote_path(sent))
    end
  end

  context "when the follow-up on a sent quote is due or late" do
    let(:lead) { create(:lead, customer: customer, status: :quoted, follow_up_date: Date.current - 14) }
    let!(:sent) { create(:quote, lead: lead, status: :sent, issued_date: Date.current - 20) }

    it "makes the call the primary action and the quote a secondary one" do
      get lead_path(lead)

      expect(summary.text).to include("Waiting on Hannah Lee")
      expect(summary.text).to include("Follow-up 14 days late.")
      expect(summary.text).to include("Call to see if they're ready to go ahead.")
      expect(primary_buttons.size).to eq(1)
      expect(primary_buttons.first["href"]).to eq("tel:6135555034")
      expect(summary.at_css("a.btn-ghost[href='#{quote_path(sent)}']")).to be_present
    end

    it "keeps the quote as the primary action while the follow-up is still ahead" do
      lead.update!(follow_up_date: Date.current + 3)

      get lead_path(lead)

      expect(primary_buttons.first["href"]).to eq(quote_path(sent))
      expect(summary.text).to include("Accept it from the quote once they say yes")
    end
  end

  context "when the customer's phone has an extension" do
    let(:customer) { create(:customer, first_name: "Hannah", last_name: "Lee", phone: "613-555-5034 ext. 12") }
    let(:lead) { create(:lead, customer: customer, status: :new) }

    it "dials the extension after a pause instead of running it into the number" do
      get lead_path(lead)

      expect(primary_buttons.first["href"]).to eq("tel:6135555034,12")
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

    it "heads the Next step with the job's own status" do
      create(:job, :from_lead, lead: lead, customer: customer, status: :on_hold)

      get lead_path(lead)

      expect(summary.text).to include("Job on hold")
      expect(summary.text).not_to include("Job started")
    end
  end

  context "when an open lead still has its job" do
    let(:lead) { create(:lead, customer: customer, status: :quoted, follow_up_date: Date.current - 4) }

    it "opens the job even though the status was set back by hand" do
      job = create(:job, :from_lead, lead: lead, customer: customer)

      get lead_path(lead)

      expect(summary.text).to include("Job started")
      expect(summary.text).not_to include("Follow-up 4 days late.")
      expect(primary_buttons.first["href"]).to eq(job_path(job))
    end
  end

  # A viewer can't call, quote or accept, and sales can't run a job: they get a report of where
  # things stand and who it's waiting on, with no instruction and no Job Blue fill.
  context "when a viewer opens a new, unassigned lead" do
    let(:lead) { create(:lead, customer: customer, status: :new, follow_up_date: Date.current - 3) }

    it "says nobody is on it yet, with no call button and no Job Blue fill" do
      sign_in_as(create(:user, :viewer))

      get lead_path(lead)

      expect(summary.text).to include("Not contacted yet")
      expect(summary.text).to include("Follow-up 3 days late. Nobody is assigned to call Hannah Lee yet.")
      expect(summary.text).not_to include("Make first contact")
      expect(summary.css(".btn-primary")).to be_empty
      expect(summary.at_css("a[href^='tel:']")).to be_nil
    end
  end

  context "when a viewer opens a lead waiting on a sent quote" do
    let(:lead) { create(:lead, customer: customer, status: :quoted, assigned_to: "Mia R.", follow_up_date: Date.current - 14) }

    it "says who's following up instead of telling the viewer to call or accept" do
      sent = create(:quote, lead: lead, status: :sent, issued_date: Date.current - 20)
      sign_in_as(create(:user, :viewer))

      get lead_path(lead)

      expect(summary.text).to include("Waiting on Hannah Lee")
      expect(summary.text).to include("Mia R. is due to follow up.")
      expect(summary.text).not_to include("Accept it from the quote")
      expect(summary.text).not_to include("Call to see")
      expect(summary.css(".btn-primary")).to be_empty
      expect(summary.at_css("a.btn-ghost[href='#{quote_path(sent)}']")).to be_present
    end
  end

  context "when sales opens a converted lead" do
    let(:lead) { create(:lead, customer: customer, status: :converted) }

    it "links to the job without a Job Blue fill, since sales can't run jobs" do
      job = create(:job, :from_lead, lead: lead, customer: customer)
      sign_in_as(create(:user, :sales))

      get lead_path(lead)

      expect(summary.text).to include("Job started")
      expect(summary.css(".btn-primary")).to be_empty
      expect(summary.at_css("a.btn-ghost[href='#{job_path(job)}']")).to be_present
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
      expect(summary.text).to include("Edit the lead to reopen it.")
      expect(primary_buttons).to be_empty
    end

    it "doesn't tell a viewer to reopen it" do
      sign_in_as(create(:user, :viewer))

      get lead_path(lead)

      expect(summary.text).to include("Closed as lost")
      expect(summary.text).not_to include("Edit the lead to reopen it")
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
