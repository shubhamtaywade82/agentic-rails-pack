# frozen_string_literal: true

require_relative "test_helper"
require_relative "../lib/solution"

class ArticleContentTest < Minitest::Test
  def setup
    @content = ArticleContent.new(article: { id: 1, content: "" }, authorized_attachment_ids: [9])
  end

  def test_rails_application_boots
    assert_predicate Rails.application, :initialized?
    assert defined?(ActionText::Content)
  end

  def test_malicious_markup_is_sanitized
    @content.update(raw_html: '<p>x</p><script>x</script><a href="javascript:bad">x</a>')
    rendered = @content.render

    refute_includes rendered, "<script>"
    refute_includes rendered, "javascript:"
    assert_includes rendered, "<p>x</p>"
  end

  def test_attachment_authorization_is_separate
    assert @content.authorize_attachable(9)
    refute @content.authorize_attachable(10)
  end

  def test_api_representation_is_stable
    assert_equal 1, @content.api_representation[:id]
    refute @content.api_representation.key?(:internal_storage_id)
  end
end
