require "minitest/autorun"
require_relative "../lib/solution"

class ExportTest < Minitest::Test
  ROWS = [{ id: 1, name: "a" }, { id: 2, name: "b" }].freeze

  def test_csv_output_is_unchanged
    assert_equal "id,name\n1,a\n2,b", CsvExport.new.call(ROWS)
  end

  def test_tsv_output_is_unchanged
    assert_equal "id\tname\n1\ta\n2\tb", TsvExport.new.call(ROWS)
  end

  def test_an_export_without_a_header_only_supplies_lines
    ids = Class.new(Export) { def line(row) = row[:id].to_s }

    assert_equal "1\n2", ids.new.call(ROWS)
  end

  def test_a_missing_line_step_is_named_in_the_error
    error = assert_raises(NotImplementedError) { Class.new(Export).new.call(ROWS) }

    assert_match(/line/, error.message)
  end
end
