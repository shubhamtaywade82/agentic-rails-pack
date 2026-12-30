require "test_helper"

class I18nTest < ActionDispatch::IntegrationTest
  test "default locale" do
    assert_equal :en, I18n.locale
  end
end
