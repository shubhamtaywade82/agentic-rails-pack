# frozen_string_literal: true

# Broken starter stub before Rails validations and database constraints are wired.
class ReusableDomainValidator < ActiveModel::EachValidator
  def validate_each(_record, _attribute, _value)
  end
end

class Organization < ActiveRecord::Base
end

class User < ActiveRecord::Base
  belongs_to :organization, optional: true
end

class Project < ActiveRecord::Base
end

class Invitation < ActiveRecord::Base
end

class TenantToken < ActiveRecord::Base
end
