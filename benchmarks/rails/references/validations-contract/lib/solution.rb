# frozen_string_literal: true

# Shared side-effect-free domain validator reusable across Active Record models.
class ReusableDomainValidator < ActiveModel::EachValidator
  SLUG_FORMAT = /\A[a-z0-9-]{3,}\z/

  def validate_each(record, attribute, value)
    pattern = options.fetch(:with, SLUG_FORMAT)
    return if value.to_s.match?(pattern)

    record.errors.add(attribute, :invalid, message: options.fetch(:message, "is invalid"))
  end
end

class Organization < ActiveRecord::Base
  validates :name, :tenant_id, presence: true
  validates :slug, reusable_domain: true
end

class User < ActiveRecord::Base
  belongs_to :organization
  validates :email, presence: true
end

class Project < ActiveRecord::Base
  validates :name, :tenant_id, presence: true
  validates :description, presence: true, on: :publish
end

class Invitation < ActiveRecord::Base
  validates :address, presence: true, if: :email_delivery?

  private

  def email_delivery?
    delivery.to_s == "email"
  end
end

# Authoritative uniqueness guarantee is backed by the composite unique index on
# (tenant_id, token) as well as the model uniqueness scope.
class TenantToken < ActiveRecord::Base
  validates :tenant_id, :token, presence: true
  validates :token, uniqueness: { scope: :tenant_id }
end
