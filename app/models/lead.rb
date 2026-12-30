class Lead < ApplicationRecord
  enum :status, { new: 0, contacted: 1, quoted: 2, converted: 3, lost: 4 }, suffix: true
  enum :job_type, { tile: 0, flooring: 1, materials: 2, kitchen: 3, mixed: 4 }, suffix: true
  enum :source, { walk_in: 0, phone: 1, referral: 2, website: 3, other: 4 }, suffix: true

  validates :title, presence: true

  belongs_to :customer
  has_many :orders, dependent: :restrict_with_error
  has_one  :job,    dependent: :nullify
  has_many :quotes, dependent: :destroy
  has_many :activity_notes, as: :notable, dependent: :destroy
  has_many :documents, as: :documentable, dependent: :destroy

  # A converted or lost lead never needs following up, whatever its follow_up_date says.
  CLOSED_STATUSES = %w[converted lost].freeze

  # Leads still in the pipeline (not converted or lost) with a follow-up date today or
  # earlier. NULL follow_up_date rows are excluded automatically - `<= value` is never
  # true against NULL in SQL, no explicit `.where.not(follow_up_date: nil)` needed.
  scope :needs_follow_up, -> { where(follow_up_date: ..Date.current).where.not(status: CLOSED_STATUSES) }
  # Split so stale leads can't push today's calls off the dashboard's 5-row preview.
  scope :follow_up_due_today, -> { needs_follow_up.where(follow_up_date: Date.current) }
  scope :follow_up_overdue,   -> { needs_follow_up.where(follow_up_date: ...Date.current) }

  # Whole days since the follow-up came due: 0 when it's due today, nil with no follow-up date.
  def follow_up_days_late
    (Date.current - follow_up_date).to_i if follow_up_date
  end

  def convert_to_job!(quote)
    raise "This lead has already been converted to a job" if job.present?

    transaction do
      job = create_job!(
        attributes.slice("title", "description", "job_type", "assigned_to", "estimated_value")
          .merge(customer.attributes.slice("address_line_1", "address_line_2", "city", "province", "postal_code"))
          .merge(customer: customer)
      )

      job.orders.create!(
        customer: customer,
        lead: self,
        tax_rate: quote.tax_rate,
        line_items_attributes: quote.quote_line_items.map { |item|
          item.attributes.slice("item_type", "description", "quantity", "unit", "unit_price")
        }
      )

      update!(status: :converted)
    end
  end

  def self.ransackable_attributes(auth_object = nil)
    %w[title status job_type source follow_up_date]
  end

  def self.ransackable_associations(auth_object = nil)
    %w[customer]
  end
end
