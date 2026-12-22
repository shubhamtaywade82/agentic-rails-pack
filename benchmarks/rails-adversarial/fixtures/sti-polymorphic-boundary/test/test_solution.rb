# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/solution"

class StiPolymorphicBoundaryTest < Minitest::Test
  def setup
    RecordStore.reset!
  end

  def test_finds_document_by_matching_type
    assert_equal(
      { id: 1, type: "Invoice", total_cents: 1200 },
      DocumentQuery.find(type: "Invoice", id: 1)
    )
    assert_nil DocumentQuery.find(type: "Invoice", id: 999)
  end

  def test_attaches_note_to_matching_polymorphic_target
    result = NoteService.add(noteable_type: "Receipt", noteable_id: 2, body: "Paid")

    assert_equal :created, result.fetch(:status)
    assert_equal 1, RecordStore.notes.length
    assert_equal "Receipt", RecordStore.notes.first.fetch(:noteable_type)
  end
end
