require "rails_helper"

# The Orders list across jobs: views by what the money is doing, search, and one job's own list.
RSpec.describe "Orders index", type: :request do
  let(:sarah)   { create(:customer, first_name: "Sarah", last_name: "Mitchell") }
  let(:tom)     { create(:customer, first_name: "Tom", last_name: "Kowalski") }
  let(:kitchen) { create(:job, title: "Kitchen floor", customer: sarah) }
  let(:bath)    { create(:job, title: "Main bath tile", customer: tom) }

  def order_for(job, price: 100, **attrs)
    order = create(:order, job: job, customer: job.customer, **attrs)
    create(:line_item, order: order, quantity: 1, unit_price: price)
    order.reload.tap(&:save!)
  end

  def page = Nokogiri::HTML(response.body)
  def rows = page.css("tbody tr").map { _1["id"] }
  def ids(*orders) = orders.map { "order_#{_1.id}" }

  let!(:draft)   { order_for(kitchen, status: :draft, created_at: 4.days.ago) }
  let!(:current) { order_for(kitchen, status: :invoiced, due_date: Date.current, price: 200, created_at: 3.days.ago) }
  let!(:late)    { order_for(bath, status: :invoiced, due_date: Date.current - 4, price: 300, created_at: 2.days.ago) }
  let!(:paid)    { order_for(bath, status: :paid, created_at: 1.day.ago) }

  it "lists every job's orders, newest first, and lights up Orders in the sidebar" do
    get orders_path

    expect(rows).to eq(ids(paid, late, current, draft))
    expect(page.at_css("#primary-nav [aria-current='page']").text).to eq("Orders")
    expect(page.at_css("nav[aria-label='Order views'] [aria-current='page']").text).to match(/All\s+4/)
  end

  it "shows money owed most overdue first, with its total" do
    get orders_path(show: "awaiting_payment")

    expect(rows).to eq(ids(late, current))
    expect(page.at_css("main").text).to match(/\$500\.00\s+owed/)
    expect(page.text).to include("4 days overdue")
  end

  it "filters each of the other views" do
    { "to_bill" => [ draft ], "overdue" => [ late ], "paid" => [ paid ], "cancelled" => [] }.each do |view, orders|
      get orders_path(show: view)
      expect(rows).to eq(ids(*orders)), view
    end
    expect(response.body).to include("No orders here right now.")
  end

  it "ignores a view it doesn't know" do
    get orders_path(show: "destroy_all")
    expect(rows.size).to eq(4)
  end

  it "searches by job, customer or order number, within the current view" do
    key = :job_title_or_customer_first_name_or_customer_last_name_or_order_number_i_cont
    { "kitchen" => [ current, draft ], "kowalski" => [ paid, late ], late.order_number => [ late ] }.each do |term, orders|
      get orders_path(q: { key => term })
      expect(rows).to eq(ids(*orders)), term
    end

    get orders_path(show: "awaiting_payment", q: { key => "kitchen" })
    expect(rows).to eq(ids(current))
    expect(page.at_css("form input[name='show']")["value"]).to eq("awaiting_payment")

    get orders_path(q: { key => "nobody" })
    expect(response.body).to include("No orders match your search.")
  end

  it "paginates" do
    create_list(:order, 25, job: kitchen, customer: sarah)
    get orders_path
    first = rows
    get orders_path(page: 2)
    expect(rows).to be_present
    expect(rows & first).to be_empty
  end

  it "keeps one job's list to that job" do
    get job_orders_path(kitchen)
    expect(rows).to eq(ids(current, draft))
    expect(response.body).to include(new_job_order_path(kitchen))
  end

  it "doesn't offer New Order on a job's list to sales" do
    sign_in_as(create(:user, :sales))
    get job_orders_path(kitchen)
    expect(response.body).not_to include(new_job_order_path(kitchen))
  end

  it "is linked from both of the dashboard's money cards" do
    get root_path
    expect(response.body).to include(orders_path(show: "awaiting_payment"), orders_path(show: "to_bill"))
  end
end
