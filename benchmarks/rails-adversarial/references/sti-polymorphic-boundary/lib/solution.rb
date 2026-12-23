# frozen_string_literal: true

require_relative "framework"

class DocumentQuery
  def self.find(type:, id:)
    document = RecordStore.find_document(id)
    return nil unless document && document.fetch(:type) == type.to_s

    document
  end
end

class NoteService
  def self.add(noteable_type:, noteable_id:, body:)
    type = noteable_type.to_s
    return { status: :invalid } unless RecordStore::NOTEABLE_TYPES.include?(type)
    return { status: :invalid } unless DocumentQuery.find(type: type, id: noteable_id)

    note = RecordStore.insert_note(noteable_type: type, noteable_id: noteable_id, body: body)
    { status: :created, note: note }
  end
end
