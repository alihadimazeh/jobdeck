require "rails_helper"

# Submits the field each page renders, so it fails if a search box goes back to Ransack's `_cont`,
# which is case-sensitive here.
RSpec.describe "Index search ignores case", type: :request do
  def search(path, term)
    get path
    field = Nokogiri::HTML(response.body).at_css("main input[type=search]")["name"]
    get path, params: { field => term }
    Nokogiri::HTML(response.body).css("tbody tr").map { |row| row.text.squish }
  end

  let!(:customer) { create(:customer, first_name: "Hannah", last_name: "Zebrowski", email: "Hannah.Z@example.com") }
  let!(:other)    { create(:customer, first_name: "Omar", last_name: "Diaz") }

  it "finds customers by name or email" do
    [ "zebrowski", "ZEBROWSKI", "hannah.z@" ].each do |term|
      expect(search(customers_path, term)).to contain_exactly(include("Zebrowski"))
    end
  end

  it "finds leads by title or customer name" do
    create(:lead, title: "Kitchen floor", customer: customer)
    create(:lead, title: "Stair runner", customer: other)

    [ "kitchen", "KITCHEN", "zebrowski" ].each do |term|
      expect(search(leads_path, term)).to contain_exactly(include("Kitchen floor"))
    end
  end

  it "finds jobs by title or customer name" do
    create(:job, title: "Kitchen floor", customer: customer)
    create(:job, title: "Stair runner", customer: other)

    [ "kitchen", "KITCHEN", "zebrowski" ].each do |term|
      expect(search(jobs_path, term)).to contain_exactly(include("Kitchen floor"))
    end
  end
end
