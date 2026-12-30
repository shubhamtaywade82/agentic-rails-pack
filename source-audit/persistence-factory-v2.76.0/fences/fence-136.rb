require "stringio"

RSpec.describe 'encrypted attribute redaction' do
  it 'does not log plaintext during an encrypted-attribute update' do
    record = create(:user, recovery_code: 'SENTINEL-OLD-SECRET')
    output = StringIO.new
    logger = ActiveSupport::Logger.new(output)
    allow(Rails).to receive(:logger).and_return(logger)

    record.update!(recovery_code: 'SENTINEL-NEW-SECRET')

    expect(record.reload.recovery_code).to eq('SENTINEL-NEW-SECRET')
    logger.flush
    expect(output.string).not_to include('SENTINEL-OLD-SECRET', 'SENTINEL-NEW-SECRET')
  end
end
