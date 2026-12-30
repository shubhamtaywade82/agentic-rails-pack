RSpec.describe ApplicationCable::Connection, type: :connection do
  it 'identifies an authenticated user from the session' do
    user = create(:user)
    cookies.signed[:user_id] = user.id

    connect

    expect(connection.current_user).to eq(user)
  end

  it 'rejects an unauthenticated connection' do
    expect { connect }.to raise_error(ActionCable::Connection::Authorization::UnauthorizedError)
  end
end
