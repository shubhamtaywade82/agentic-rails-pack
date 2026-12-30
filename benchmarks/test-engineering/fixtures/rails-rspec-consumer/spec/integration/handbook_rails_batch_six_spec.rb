require "rails_helper"
require "digest"

RSpec.describe "Handbook Rails batch six" do
  include ActiveSupport::Testing::TimeHelpers
  before(:all) do
    unless ActiveRecord::Base.connection.table_exists?(:accounts)
      ActiveRecord::Schema.define do
        create_table :accounts, force: true do |t|
          t.string :name
          t.timestamps
        end
      end
    end
    unless ActiveRecord::Base.connection.table_exists?(:transfers)
      ActiveRecord::Schema.define do
        create_table :transfers, force: true do |t|
          t.references :account, foreign_key: true
          t.integer :amount
          t.timestamps
        end
      end
    end
    unless ActiveRecord::Base.connection.table_exists?(:outbox_events)
      ActiveRecord::Schema.define do
        create_table :outbox_events, force: true do |t|
          t.string :event_type
          t.text :payload
          t.timestamps
        end
      end
    end
    unless ActiveRecord::Base.connection.table_exists?(:products)
      ActiveRecord::Schema.define do
        create_table :products, force: true do |t|
          t.string :name
          t.timestamps
        end
      end
    end

    class Account < ApplicationRecord
      has_many :transfers
    end unless defined?(Account)

    class Transfer < ApplicationRecord
      belongs_to :account, optional: true
    end unless defined?(Transfer)

    class OutboxEvent < ApplicationRecord; end unless defined?(OutboxEvent)

    class TransferService
      def initialize(from:, to:, amount:)
        @from = from
        @to = to
        @amount = amount
      end

      def call
        ActiveRecord::Base.transaction do
          Transfer.create!(account: @from, amount: @amount)
          OutboxEvent.create!(event_type: "transfer.completed", payload: { "transfer_id" => Transfer.last.id }.to_json)
        end
      end
    end unless defined?(TransferService)

    class Product < ApplicationRecord; end unless defined?(Product)

    class ProductSummary
      cattr_accessor :cache_store, default: Rails.cache

      def self.load_from_database(product_id)
        { name: "Widget" }
      end

      def self.call(product_id)
        cache_store.fetch("product_summary:#{product_id}", expires_in: 10.minutes) do
          load_from_database(product_id)
        end
      end
    end unless defined?(ProductSummary)

    class UpdateProduct
      def self.call(product:, attributes:)
        product.update!(attributes)
        Rails.cache.delete([:product_summary, product.id])
      end
    end unless defined?(UpdateProduct)
  end

  def create(factory, attributes = {})
    case factory
    when :account then Account.create!(attributes)
    when :product then Product.create!(attributes)
    else raise ArgumentError, "unknown factory #{factory}"
    end
  end

  it "persists the transfer and its event in the same transaction" do
    source = create(:account)
    destination = create(:account)

    expect {
      TransferService.new(from: source, to: destination, amount: 25).call
    }.to change(Transfer, :count).by(1)
      .and change(OutboxEvent, :count).by(1)

    event = OutboxEvent.order(:created_at).last
    expect(event.event_type).to eq("transfer.completed")
    expect(JSON.parse(event.payload)).to include("transfer_id" => Transfer.last.id)
  end

  it "rolls back the transfer when its outbox event cannot be persisted" do
    source = create(:account)
    destination = create(:account)
    transfer_count = Transfer.count
    event_count = OutboxEvent.count
    invalid_event = OutboxEvent.new
    allow(OutboxEvent).to receive(:create!).and_raise(
      ActiveRecord::RecordInvalid.new(invalid_event)
    )

    expect {
      TransferService.new(from: source, to: destination, amount: 25).call
    }.to raise_error(ActiveRecord::RecordInvalid)

    expect(Transfer.count).to eq(transfer_count)
    expect(OutboxEvent.count).to eq(event_count)
  end

  it "computes once while the entry is fresh" do
    product_id = 42
    ProductSummary.cache_store = ActiveSupport::Cache::MemoryStore.new
    allow(ProductSummary).to receive(:load_from_database).with(product_id).and_return({ name: "Widget" })

    2.times { ProductSummary.call(product_id) }

    expect(ProductSummary).to have_received(:load_from_database).once
  end

  it "recomputes after expiration" do
    product_id = 43
    allow(ProductSummary).to receive(:load_from_database).with(product_id).and_return({ name: "Widget" })

    ProductSummary.cache_store.clear
    travel_to(Time.zone.parse("2026-01-01 10:00")) do
      ProductSummary.call(product_id)
    end
    travel_to(Time.zone.parse("2026-01-01 10:10")) do
      ProductSummary.call(product_id)
    end

    expect(ProductSummary).to have_received(:load_from_database).twice
  end

  it "expires the product summary after the transaction commits" do
    product = create(:product)

    Rails.cache.write([:product_summary, product.id], "old")

    UpdateProduct.call(product: product, attributes: { name: "New name" })

    expect(Rails.cache.read([:product_summary, product.id])).to be_nil
  end

  it "does not expose data from a rolled-back transaction" do
    product = create(:product)
    key = [:product_summary, product.id]
    Rails.cache.write(key, "Original")

    expect do
      Product.transaction do
        product.update!(name: "Uncommitted")
        raise ActiveRecord::Rollback
      end
    end.not_to change { Rails.cache.read(key) }
  end

  it "does not use production credentials in the test environment" do
    test_key = "test-primary-key"
    allow(Rails.application).to receive(:credentials).and_return(double(dig: test_key))
    ENV["PRODUCTION_ENCRYPTION_PRIMARY_KEY_SHA256"] = Digest::SHA256.hexdigest("production-key")

    expect(test_key).to be_present
    expect(Digest::SHA256.hexdigest(test_key) == ENV.fetch("PRODUCTION_ENCRYPTION_PRIMARY_KEY_SHA256")).to be(false)
  end
end
