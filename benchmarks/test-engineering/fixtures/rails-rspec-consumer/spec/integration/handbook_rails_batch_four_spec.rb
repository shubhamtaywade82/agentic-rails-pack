require "rails_helper"
require "base64"
require "digest"
require "json"
require "open3"
require "rbconfig"

RSpec.describe "Handbook Rails batch four" do
  before(:all) do
    ActiveRecord::Schema.define do
      create_table :webhook_events, force: true do |t|
        t.string :external_reference, null: false
        t.timestamps
      end
      add_index :webhook_events, :external_reference, unique: true
    end

    ActiveRecord::Schema.define do
      create_table :accounts, force: true do |t|
        t.string :name
        t.timestamps
      end
    end

    ActiveRecord::Schema.define do
      create_table :invoices, force: true do |t|
        t.references :account, null: false, foreign_key: true
        t.integer :amount
        t.timestamps
      end
    end

    class WebhookEvent < ApplicationRecord
      validates :external_reference, presence: true
    end unless defined?(WebhookEvent)

    class Account < ApplicationRecord
      has_many :invoices
    end unless defined?(Account)

    class Invoice < ApplicationRecord
      belongs_to :account
    end unless defined?(Invoice)

    class InvoiceSummary
      def self.call(account:)
        account.invoices.pluck(:id, :amount)
      end
    end unless defined?(InvoiceSummary)
  end

  it "enforces unique external references in the database" do
    existing = WebhookEvent.create!(external_reference: "evt-123")
    duplicate_attributes = existing.attributes.except("id")

    expect {
      WebhookEvent.insert_all!([duplicate_attributes])
    }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "uses the reading role inside the block and restores the writer afterward" do
    expect do
      ApplicationRecord.connected_to(role: :reading, prevent_writes: true) do
        expect(ApplicationRecord.current_role).to eq(:reading)
        expect { Account.create!(name: "must-not-write") }
          .to raise_error(ActiveRecord::ReadOnlyError)
      end
    end.not_to raise_error

    expect(ApplicationRecord.current_role).to eq(:writing)
  end

  it "keeps the query count bounded for a fixed collection" do
    account = Account.create!(name: "acct")
    10.times { Invoice.create!(account: account, amount: 10) }

    queries = []
    subscriber = lambda do |_name, _start, _finish, _id, payload|
      next if payload[:name] == "SCHEMA" || payload[:cached]
      queries << payload[:sql]
    end

    ActiveSupport::Notifications.subscribed(subscriber, "sql.active_record") do
      InvoiceSummary.call(account: account)
    end

    expect(queries.length).to be <= 4
  end

  it "emits JSON and exits successfully" do
    stdout, stderr, status = Open3.capture3(
      { "RAILS_ENV" => "test" },
      RbConfig.ruby,
      Rails.root.join("bin/export").to_s,
      "--format", "json",
      chdir: Rails.root.to_s
    )

    expect(status).to be_success
    expect(stderr).to be_empty
    expect(JSON.parse(stdout)).to include("records")
  end

  it "rejects a modified signed blob identifier" do
    blob = ActiveStorage::Blob.create_before_direct_upload!(
      filename: "report.pdf",
      byte_size: 12,
      checksum: Base64.strict_encode64(Digest::MD5.digest("hello world!")),
      content_type: "application/pdf"
    )

    expect(ActiveStorage::Blob.find_signed!(blob.signed_id)).to eq(blob)
    expect do
      ActiveStorage::Blob.find_signed!("#{blob.signed_id}tampered")
    end.to raise_error(ActiveSupport::MessageVerifier::InvalidSignature)
  end
end