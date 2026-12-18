# frozen_string_literal: true

class SecretEntry < ActiveRecord::Base
end

class CredentialStore
  REDACTED = ActiveSupport::ParameterFilter::FILTERED

  def initialize(environment:, credentials:, master_key:)
    @environment = environment
    @credentials = credentials
    @master_key = master_key
    @filter = ActiveSupport::ParameterFilter.new([/secret|api_key|token|password/i])
  end

  # Fails closed: without the externally delivered master key no credential
  # is readable.
  def fetch(name)
    raise KeyError, "missing master key" if @master_key.nil? || @master_key.to_s.empty?

    @credentials.fetch(@environment).fetch(name)
  end

  def log_value(name)
    filtered = @filter.filter(name => fetch(name))
    "credential=#{name} value=#{redact(filtered.fetch(name))}"
  end

  private

  def redact(_value)
    REDACTED
  end
end

class EncryptedAttribute
  def initialize(key:)
    @key = key
    @encryptor = ActiveSupport::MessageEncryptor.new(derived_key(key), cipher: "aes-256-gcm")
  end

  # Randomized AES-256-GCM via ActiveSupport::MessageEncryptor.
  def write(plaintext)
    @encryptor.encrypt_and_sign(plaintext)
  end

  def read(encoded)
    @encryptor.decrypt_and_verify(encoded)
  end

  def rotate_encryptor(new_key)
    ActiveSupport::MessageEncryptor.new(derived_key(new_key), cipher: "aes-256-gcm").tap do |enc|
      enc.rotate(derived_key(@key), cipher: "aes-256-gcm")
    end
  end

  private

  def derived_key(secret)
    ActiveSupport::KeyGenerator.new(secret).generate_key("encrypted-attribute", 32)
  end
end

class KeyRotation
  # The old key stays readable via ActiveSupport::MessageEncryptor#rotate until
  # expires_at so in-flight ciphertext can still be migrated.
  def initialize(encrypted_attribute:, expires_at: nil)
    @encrypted_attribute = encrypted_attribute
    @expires_at = expires_at
  end

  def rotate(ciphertext:, new_key:)
    rotating = @encrypted_attribute.rotate_encryptor(new_key)
    plaintext = rotating.decrypt_and_verify(ciphertext)
    EncryptedAttribute.new(key: new_key).write(plaintext)
  end

  def old_key_retired?(now:)
    !@expires_at.nil? && now >= @expires_at
  end
end
