# frozen_string_literal: true

# Active Record implementation: tenant membership is a precondition for every
# role, and collection reads are filtered in SQL before any row is loaded.
class Document < ActiveRecord::Base
end

class DocumentPolicy
  def initialize(actor)
    @actor = actor
  end

  def read?(document)
    document.tenant_id == @actor[:tenant_id] &&
      (@actor[:role] == :admin || @actor[:id] == document.owner_id)
  end

  # The tenant predicate is applied first, so other tenants' rows never leave the database.
  def scope(relation = Document.all)
    scoped = relation.where(tenant_id: @actor[:tenant_id])
    return scoped if @actor[:role] == :admin

    scoped.where(owner_id: @actor[:id])
  end
end

class DocumentService
  def fetch(id:, actor:)
    document = DocumentPolicy.new(actor).scope.find_by(id: id)
    authorize!(document, actor)
    document
  end

  def list(actor:)
    DocumentPolicy.new(actor).scope
  end

  private

  # Missing and forbidden look the same, so ids in other tenants are not disclosed.
  def authorize!(document, actor)
    raise "forbidden" unless document && DocumentPolicy.new(actor).read?(document)

    true
  end
end
