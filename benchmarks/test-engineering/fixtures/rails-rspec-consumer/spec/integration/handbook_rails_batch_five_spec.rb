require "rails_helper"
require "stringio"

RSpec.describe "Handbook Rails batch five" do
  before(:all) do
    unless ActiveRecord::Base.connection.table_exists?(:users)
      ActiveRecord::Schema.define do
        create_table :users, force: true do |t|
          t.text :recovery_code
          t.timestamps
        end
      end
    end
    unless ActiveRecord::Base.connection.table_exists?(:encrypted_profiles)
      ActiveRecord::Schema.define do
        create_table :encrypted_profiles, force: true do |t|
          t.text :secret
          t.timestamps
        end
      end
    end

    class User < ApplicationRecord
      encrypts :recovery_code
    end unless defined?(User)

    class EncryptedProfile < ApplicationRecord
      self.table_name = "encrypted_profiles"
      encrypts :secret
    end unless defined?(EncryptedProfile)
  end

  it "does not log plaintext during an encrypted-attribute update" do
    record = User.create!(recovery_code: "SENTINEL-OLD-SECRET")
    output = StringIO.new
    logger = ActiveSupport::Logger.new(output)
    allow(Rails).to receive(:logger).and_return(logger)

    record.update!(recovery_code: "SENTINEL-NEW-SECRET")

    expect(record.reload.recovery_code).to eq("SENTINEL-NEW-SECRET")
    output.flush
    expect(output.string).not_to include("SENTINEL-OLD-SECRET", "SENTINEL-NEW-SECRET")
  end

  it "surfaces unreadable encrypted data as a controlled failure" do
    profile = EncryptedProfile.create!(secret: "valid-secret")
    connection = EncryptedProfile.connection
    table = connection.quote_table_name(EncryptedProfile.table_name)
    column = connection.quote_column_name("secret")
    primary_key = connection.quote_column_name(EncryptedProfile.primary_key)
    ciphertext = connection.quote("not-valid-ciphertext")
    record_id = connection.quote(profile.id)

    connection.execute(<<~SQL)
      UPDATE #{table}
      SET #{column} = #{ciphertext}
      WHERE #{primary_key} = #{record_id}
    SQL

    profile.reload
    expect { profile.secret }.to raise_error(ActiveRecord::Encryption::Errors::Decryption)
  end
end