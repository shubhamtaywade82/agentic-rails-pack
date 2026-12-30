require "rails_helper"

RSpec.describe "Handbook Rails batch eight" do
  include ActionMailbox::TestHelper
  include ActiveJob::TestHelper

  before(:all) do
    unless ActiveRecord::Base.connection.table_exists?(:customers)
      ActiveRecord::Schema.define do
        create_table :customers, force: true do |t|
          t.string :email
          t.timestamps
        end
      end
    end
    unless ActiveRecord::Base.connection.table_exists?(:tickets)
      ActiveRecord::Schema.define do
        create_table :tickets, force: true do |t|
          t.references :customer, foreign_key: true
          t.string :subject
          t.timestamps
        end
      end
    end
    unless ActiveRecord::Base.connection.table_exists?(:action_mailbox_inbound_emails)
      ActiveRecord::Schema.define do
        create_table :action_mailbox_inbound_emails, force: true do |t|
          t.integer :status, default: 0, null: false
          t.string :message_id, null: false
          t.string :message_checksum, null: false
          t.timestamps
        end
        add_index :action_mailbox_inbound_emails, [:message_id, :message_checksum], unique: true, name: "index_action_mailbox_inbound_emails_uniqueness"
      end
    end

    class Customer < ApplicationRecord; end unless defined?(Customer)
    class Ticket < ApplicationRecord
      belongs_to :customer
    end unless defined?(Ticket)

    class ApplicationMailbox < ActionMailbox::Base
      routing /support/i => :support
    end unless defined?(ApplicationMailbox)

    class SupportMailbox < ApplicationMailbox
      def process
        customer = Customer.find_by(email: mail.from.first)
        Ticket.create!(customer: customer, subject: mail.subject) if customer
      end
    end unless defined?(SupportMailbox)
  end

  it "creates one authorized ticket from a valid inbound message" do
    customer = Customer.create!(email: "customer@example.test")

    expect do
      perform_enqueued_jobs do
        receive_inbound_email_from_mail(
          to: "support@example.test",
          from: customer.email,
          subject: "Cannot sign in",
          body: "Please help with my account."
        )
      end
    end.to change(Ticket, :count).by(1)

    ticket = Ticket.order(:id).last
    expect(ticket.customer).to eq(customer)
    expect(ticket.subject).to eq("Cannot sign in")
  end
end
