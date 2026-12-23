# frozen_string_literal: true

require "minitest/autorun"
require "slug"

class SlugTest < Minitest::Test
  def test_slugifies_title_cased_input
    assert_equal("four-great-ruby-books", Slug.call("Four Great Ruby Books!"))
  end

  def test_collapses_repeated_separators
    assert_equal("a-b", Slug.call("a --  b"))
  end
end
