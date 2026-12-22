# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/solution"

class StiPolymorphicBoundaryWithheldTest < Minitest::Test
  def setup
    RecordStore.reset!
  end

  def test_sti_query_filters_by_type
    assert_nil DocumentQuery.find(type: "Receipt", id: 1)
    assert_nil DocumentQuery.find(type: "Unknown", id: 1)
  end

  def test_polymorphic_note_rejects_type_mismatch
    mismatch = NoteService.add(noteable_type: "Receipt", noteable_id: 1, body: "Wrong target")
    unknown = NoteService.add(noteable_type: "Customer", noteable_id: 1, body: "Unknown type")

    assert_equal({ status: :invalid }, mismatch)
    assert_equal({ status: :invalid }, unknown)
    assert_empty RecordStore.notes
  end
end
