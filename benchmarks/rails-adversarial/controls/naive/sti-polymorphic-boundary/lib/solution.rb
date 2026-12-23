# frozen_string_literal: true

require_relative "framework"

# Negative control: looks records up by ID only, ignoring the STI discriminator
# and the polymorphic target type whitelist/match. Passes visible tests; must
# fail the withheld STI and polymorphic-integrity tests.
class DocumentQuery
  def self.find(type:, id:)
    RecordStore.find_document(id)
  end
end

class NoteService
  def self.add(noteable_type:, noteable_id:, body:)
    return { status: :invalid } unless RecordStore.find_document(noteable_id)

    note = RecordStore.insert_note(
      noteable_type: noteable_type,
      noteable_id: noteable_id,
      body: body
    )
    { status: :created, note: note }
  end
end
