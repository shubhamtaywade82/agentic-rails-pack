RSpec.describe EncryptedProfile do
  it 'surfaces unreadable encrypted data as a controlled failure' do
    profile = create(:encrypted_profile)
    connection = described_class.connection
    table = connection.quote_table_name(described_class.table_name)
    column = connection.quote_column_name('secret')
    primary_key = connection.quote_column_name(described_class.primary_key)
    ciphertext = connection.quote('not-valid-ciphertext')
    record_id = connection.quote(profile.id)

    # Write malformed ciphertext below the Active Record type-casting layer.
    connection.execute(<<~SQL)
      UPDATE #{table}
      SET #{column} = #{ciphertext}
      WHERE #{primary_key} = #{record_id}
    SQL

    profile.reload
    expect { profile.secret }
      .to raise_error(ActiveRecord::Encryption::Errors::Decryption)
  end
end
