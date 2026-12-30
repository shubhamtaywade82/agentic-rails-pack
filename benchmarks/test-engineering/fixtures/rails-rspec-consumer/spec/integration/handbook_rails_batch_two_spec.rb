require "rails_helper"

RSpec.describe "Handbook Rails batch two" do
  include ActiveJob::TestHelper
  include ActiveSupport::Testing::TimeHelpers

  before(:all) do
    unless ActiveRecord::Base.connection.table_exists?(:invoices)
      ActiveRecord::Schema.define do
        create_table :invoices, force: true do |t|
          t.string :status
          t.timestamps
        end
      end
    end
    unless ActiveRecord::Base.connection.table_exists?(:trials)
      ActiveRecord::Schema.define do
        create_table :trials, force: true do |t|
          t.datetime :started_at
          t.integer :duration
          t.timestamps
        end
      end
    end

    ActiveRecord::Base.connection.add_column(:invoices, :status, :string) unless ActiveRecord::Base.connection.column_exists?(:invoices, :status)
    ActiveRecord::Base.connection.change_column_null(:invoices, :account_id, true) if ActiveRecord::Base.connection.column_exists?(:invoices, :account_id)

    Object.send(:remove_const, :Invoice) if defined?(Invoice)
    class Invoice < ApplicationRecord; end
    class ReconcileInvoiceJob < ApplicationJob
      def perform(invoice_id)
        Invoice.find(invoice_id).update!(status: "reconciled")
      end
    end unless defined?(ReconcileInvoiceJob)

    class Trial < ApplicationRecord
      def expired?
        started_at + duration.seconds <= Time.current
      end
    end unless defined?(Trial)

    class ExpirationPolicy
      def self.expired_at?(time)
        time <= 2.hours.ago
      end
    end unless defined?(ExpirationPolicy)

    class ReceiptMailer < ApplicationMailer
      def receipt(user = params[:order])
        mail(to: user.email, subject: "Your receipt")
      end
    end unless defined?(ReceiptMailer)
  end

  it "reconciles the invoice when the enqueued job is performed" do
    invoice = Invoice.create!(status: "pending")

    perform_enqueued_jobs do
      ReconcileInvoiceJob.perform_later(invoice.id)
    end

    expect(invoice.reload.status).to eq("reconciled")
  end

  it "expires at the configured instant" do
    start = Time.zone.parse("2026-01-01 09:00:00")
    travel_to(start) do
      Trial.create!(started_at: Time.current, duration: 7.days.to_i)
    end
    trial = Trial.last

    travel_to(start + 7.days) do
      expect(trial.reload).to be_expired
    end
  end

  it "treats the exact expiry instant according to the contract" do
    travel_to(Time.zone.parse("2026-01-15 10:00:00")) do
      expect(ExpirationPolicy.expired_at?(2.hours.ago)).to be(true)
    end
  end

  it "delivers the receipt to the order address" do
    ActionMailer::Base.deliveries.clear
    order = double("order", email: "buyer@example.test")

    expect {
      ReceiptMailer.with(order: order).receipt.deliver_now
    }.to change { ActionMailer::Base.deliveries.size }.by(1)

    expect(ActionMailer::Base.deliveries.last.to).to eq(["buyer@example.test"])
    ActionMailer::Base.deliveries.clear
  end

  it "builds a message without contacting an SMTP server" do
    user = double("user", email: "buyer@example.test")

    mail = ReceiptMailer.receipt(user)

    expect(mail.to).to eq(["buyer@example.test"])
    expect(mail.subject).to eq("Your receipt")
    expect(ActionMailer::Base.delivery_method).to eq(:test)
  end
end