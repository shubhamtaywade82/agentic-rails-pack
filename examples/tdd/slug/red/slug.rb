# frozen_string_literal: true

# Intentional RED-phase placeholder: the public seam exists, but behavior has
# not been implemented. The shared contract should fail with nil results.
class Slug
  def self.call(_title)
    nil
  end
end
