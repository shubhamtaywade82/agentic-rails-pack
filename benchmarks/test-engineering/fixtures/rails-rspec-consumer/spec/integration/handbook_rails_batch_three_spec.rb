require "rails_helper"

RSpec.describe "Handbook Rails batch three", type: :request do
  before(:all) do
    unless ActiveRecord::Base.connection.table_exists?(:webhook_events)
      ActiveRecord::Schema.define do
        create_table :webhook_events, force: true do |t|
          t.string :external_reference, null: false
          t.timestamps
        end
        add_index :webhook_events, :external_reference, unique: true
      end
    end

    class WebhookEvent < ApplicationRecord
      validates :external_reference, presence: true
    end unless defined?(WebhookEvent)

    I18n.available_locales = [:en, :fr, :fr_CA]
    I18n.default_locale = :en
    I18n.backend.store_translations(:en, {
      shared: { application_name: "Example" },
    })
    I18n.backend.store_translations(:fr_CA, {
      date: { formats: { short: "%d/%m/%Y" } },
    })
    begin
      I18n.backend.class.include(I18n::Backend::Fallbacks)
    rescue StandardError
      nil
    end
    I18n.fallbacks.map(:fr_CA => [:fr_CA, :en])

    I18n.backend.store_translations(:fr, {
      activemodel: { attributes: { user: { email: "Adresse e-mail" } } },
      errors: {
        models: { user: { attributes: { email: { invalid: "n'est pas valide", blank: "ne peut pas être vide" } } } },
        attributes: { email: { invalid: "n'est pas valide" } },
        messages: { invalid: "n'est pas valide", blank: "ne peut pas être vide" },
      },
    })
  end

  it "enforces unique external references in the database" do
    existing = WebhookEvent.create!(external_reference: "evt-123")
    duplicate_attributes = existing.attributes.except("id")

    expect {
      WebhookEvent.insert_all!([duplicate_attributes])
    }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "renders the requested supported locale" do
    get root_path(locale: :fr)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Bienvenue")
  end

  it "rejects an unsupported locale" do
    expect do
      get root_path(locale: :zz)
    end.to raise_error(I18n::InvalidLocale)
  end

  it "uses the regional translation before the language fallback" do
    expect(I18n.t("date.formats.short", locale: :fr_CA)).to eq("%d/%m/%Y")
  end

  it "uses the default locale only for keys absent from the regional chain" do
    expect(I18n.t("shared.application_name", locale: :fr_CA)).to eq("Example")
  end

  it "returns the localized attribute label" do
    user_class = Class.new do
      include ActiveModel::Model
      include ActiveModel::Validations
      attr_accessor :email
      validates :email, format: { with: /\A[^@\s]+@[^@\s]+\z/ }
    end
    user_class.define_singleton_method(:model_name) { ActiveModel::Name.new(user_class, nil, "User") }
    label = I18n.with_locale(:fr) { user_class.human_attribute_name(:email) }
    expect(label).to eq("Adresse e-mail")
  end

  it "localizes validation errors" do
    user_class = Class.new do
      include ActiveModel::Model
      include ActiveModel::Validations
      attr_accessor :email
      validates :email, format: { with: /\A[^@\s]+\z/ }
    end
    user_class.define_singleton_method(:model_name) { ActiveModel::Name.new(user_class, nil, "User") }

    user = user_class.new(email: "invalid@example.com")
    I18n.with_locale(:fr) { user.valid? }

    I18n.with_locale(:fr) do
      expect(user.errors.full_messages).to include("Adresse e-mail n'est pas valide")
    end
  end
end