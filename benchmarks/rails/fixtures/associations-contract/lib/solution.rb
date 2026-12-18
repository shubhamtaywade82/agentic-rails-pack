# frozen_string_literal: true

class Account < ActiveRecord::Base
end

class Project < ActiveRecord::Base
end

class Membership < ActiveRecord::Base
end

class Attachment < ActiveRecord::Base
end

class AttachmentTarget
  ALLOWED_TYPES = %w[Account Project].freeze

  attr_reader :type

  def initialize(type:)
    @type = type
  end
end

class AssociationContract
  def initialize(account:)
    @account = account
  end

  def recent_project_names
    @account.memberships.map { |membership| membership.project.name }
  end

  def autosave!(_project)
  end
end
