# frozen_string_literal: true

module RecordStore
  NOTEABLE_TYPES = %w[Invoice Receipt].freeze

  class << self
    attr_reader :notes

    def reset!
      @documents = [
        { id: 1, type: "Invoice", total_cents: 1200 },
        { id: 2, type: "Receipt", total_cents: 500 }
      ]
      @notes = []
    end

    def find_document(id)
      @documents.find { |document| document.fetch(:id) == id }&.dup
    end

    def insert_note(noteable_type:, noteable_id:, body:)
      note = {
        id: @notes.length + 1,
        noteable_type: noteable_type.to_s,
        noteable_id: noteable_id,
        body: body
      }
      @notes << note
      note.dup
    end
  end
end

RecordStore.reset!
