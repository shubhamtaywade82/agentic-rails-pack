# frozen_string_literal: true

require "minitest/autorun"
require_relative "../slug_normalizer"

class SlugNormalizerTest < Minitest::Test
  def test_trims_surrounding_whitespace_and_normalizes_case
    assert_equal("rails-testing", TestingHandbookExamples::SlugNormalizer.call("  Rails Testing  "))
  end

  def test_collapses_punctuation_into_a_single_separator
    assert_equal("rails-rspec-minitest", TestingHandbookExamples::SlugNormalizer.call("Rails / RSpec & Minitest"))
  end

  def test_returns_an_empty_string_for_blank_input
    assert_equal("", TestingHandbookExamples::SlugNormalizer.call("   "))
  end
end
