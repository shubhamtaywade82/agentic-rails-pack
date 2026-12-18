# frozen_string_literal: true

class Account < ActiveRecord::Base
  has_many :memberships, dependent: :destroy
  has_many :projects, through: :memberships
  has_many :attachments, as: :attachable, dependent: :destroy
end

class Project < ActiveRecord::Base
  has_many :memberships, dependent: :destroy
  has_many :accounts, through: :memberships
  has_many :attachments, as: :attachable, dependent: :destroy
end

class Membership < ActiveRecord::Base
  belongs_to :account
  belongs_to :project

  validates :state, presence: true
end

# Polymorphic attachable types are checked against an explicit allowlist rather
# than dynamic constantization of arbitrary input.
class AttachmentTarget
  ALLOWED_TYPES = %w[Account Project].freeze

  attr_reader :type

  def initialize(type:)
    raise ArgumentError, "unsupported attachable type: #{type}" unless ALLOWED_TYPES.include?(type.to_s)

    @type = type.to_s
  end
end

class Attachment < ActiveRecord::Base
  belongs_to :attachable, polymorphic: true

  validates :attachable_type, inclusion: { in: AttachmentTarget::ALLOWED_TYPES }
end

class AssociationContract
  def initialize(account:)
    @account = account
  end

  # Eager-load projects with strict_loading enabled so any N+1 miss fails fast.
  def recent_project_names
    @account.memberships.strict_loading.includes(:project).order(:id).limit(3).map do |membership|
      membership.project.name
    end
  end

  def autosave!(project)
    raise ArgumentError, "cross-tenant project" unless project.tenant_id == @account.tenant_id

    ActiveRecord::Base.transaction do
      @account.memberships.create!(project: project, state: "active")
    end
  end
end
