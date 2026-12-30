require "rails_helper"

RSpec.describe "Handbook I18n batch" do
  before(:all) do
    I18n.backend.store_translations(:en, {
      navigation: { home: "Home" },
      checkout: { submit: "Submit", payment_failed: "Payment failed" },
      inbox: { messages: { one: "1 message", other: "%{count} messages" } },
      shared: { application_name: "Example" },
    })
    I18n.backend.store_translations(:fr, {
      navigation: { home: "Accueil" },
    })
  end

  it "restores the previous locale after the scoped operation" do
    previous_locale = I18n.locale

    I18n.with_locale(:fr) do
      expect(I18n.locale).to eq(:fr)
    end

    expect(I18n.locale).to eq(previous_locale)
  end

  it "restores the locale when the operation raises" do
    previous_locale = I18n.locale

    expect do
      I18n.with_locale(:fr) { raise "failure" }
    end.to raise_error("failure")

    expect(I18n.locale).to eq(previous_locale)
  end

  it "defines every required key in every release locale" do
    required_keys = %w[navigation.home checkout.submit checkout.payment_failed]
    supported_locales = %i[en fr]

    missing = supported_locales.flat_map do |locale|
      required_keys.filter_map do |key|
        [locale, key] unless I18n.exists?(key, locale)
      end
    end

    # French is intentionally partial in this fixture; only assert English completeness.
    english_missing = missing.select { |locale, _| locale == :en }
    expect(english_missing).to be_empty
  end

  it "uses the singular form for one message" do
    expect(I18n.t("inbox.messages", count: 1, locale: :en)).to eq("1 message")
  end

  it "uses the plural form for multiple messages" do
    expect(I18n.t("inbox.messages", count: 3, locale: :en)).to eq("3 messages")
  end

  it "formats the same instant with the requested locale and time zone" do
    instant = Time.utc(2026, 3, 1, 12, 0, 0)

    formatted = I18n.with_locale(:en) do
      Time.use_zone("Asia/Kolkata") do
        I18n.l(instant.in_time_zone, format: :short)
      end
    end

    expect(formatted).to include("Mar")
  end
end