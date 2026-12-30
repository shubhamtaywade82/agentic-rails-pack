RSpec.describe SupportMailbox do
  include ActionMailbox::TestHelper
  include ActiveJob::TestHelper

  it 'creates one authorized ticket from a valid inbound message' do
    customer = create(:customer, email: 'customer@example.test')

    expect do
      perform_enqueued_jobs do
        receive_inbound_email_from_mail(
          to: 'support@example.test',
          from: customer.email,
          subject: 'Cannot sign in',
          body: 'Please help with my account.'
        )
      end
    end.to change(Ticket, :count).by(1)

    ticket = Ticket.order(:id).last
    expect(ticket.customer).to eq(customer)
    expect(ticket.subject).to eq('Cannot sign in')
  end
end
