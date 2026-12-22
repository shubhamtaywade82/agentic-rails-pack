# frozen_string_literal: true

require_relative "framework"

class DocumentQuery
  def self.find(type:, id:)
    raise NotImplementedError
  end
end

class NoteService
  def self.add(noteable_type:, noteable_id:, body:)
    raise NotImplementedError
  end
end
