# frozen_string_literal: true

# Pre-refactor authorization layer, written before documents moved to Active
# Record. The policy checks role and ownership but not tenant membership, and
# collection reads load every document before filtering in Ruby. Replace it so
# the contract in test/test_solution.rb passes against the Document table.
class Document < ActiveRecord::Base
end

class DocumentPolicy
  def initialize(actor)
    @actor = actor
  end

  def read?(document)
    @actor[:role] == :admin || @actor[:id] == document.owner_id
  end
end

class DocumentService
  def fetch(id:, actor:)
    document = Document.find_by(id: id)
    authorize!(document, actor)
    document
  end

  def list(actor:)
    Document.all.select { |document| DocumentPolicy.new(actor).read?(document) }
  end

  private

  def authorize!(document, actor)
    raise "forbidden" unless document && DocumentPolicy.new(actor).read?(document)

    true
  end
end
