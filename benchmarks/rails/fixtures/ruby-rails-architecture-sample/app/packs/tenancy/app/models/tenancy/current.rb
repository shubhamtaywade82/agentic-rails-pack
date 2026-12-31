module Tenancy
  class Current < ActiveSupport::CurrentAttributes
    attribute :account_id
  end
end
