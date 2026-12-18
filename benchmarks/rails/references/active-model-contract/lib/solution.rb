# frozen_string_literal: true

class SignupForm
  include ActiveModel::Model
  include ActiveModel::Attributes
  include ActiveModel::Serializers::JSON

  attribute :name, :string
  attribute :email, :string
  attribute :password, :string

  validates :name, presence: true
  validates :email, format: { with: /\A[^@\s]+@[^@\s]+\z/ }
  validates :password, length: { minimum: 8 }

  def valid?(context = nil)
    super
  end

  def to_model
    super
  end

  # Preserves ActiveModel::Model errors and model_name contract.
  def as_json(options = {})
    super({ only: %w[name email] }.merge(options))
  end
end
