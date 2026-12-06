class User < ApplicationRecord
  # viewer is 0 deliberately: the column default (0) lands anyone created
  # without an explicit role at the least-privileged one.
  enum :role, { viewer: 0, sales: 1, project_manager: 2, admin: 3 }

  has_secure_password
  has_many :sessions, dependent: :destroy

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :email, presence: true, uniqueness: { case_sensitive: false },
    format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 8 }, allow_nil: true
  # has_secure_password skips a blank password, so a set/reset save would succeed while
  # changing nothing. The pages that set a password save with this context, which makes
  # the field required there and nowhere else (admin edits, the throwaway invite password).
  validates :password, presence: true, on: :password_change

  # Salted into the generated token so it stops validating the moment the
  # password changes (has_secure_password exposes #password_salt for this).
  generates_token_for :password_reset, expires_in: 15.minutes do
    password_salt&.last(10)
  end

  # Longer-lived than :password_reset since an admin-sent invite email may sit
  # unopened for a day or two; same salting trick, so it also dies the moment
  # the invited user sets their real password.
  generates_token_for :account_setup, expires_in: 7.days do
    password_salt&.last(10)
  end
end
