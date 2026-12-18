# frozen_string_literal: true

class ProcessedInboundMessage < ActiveRecord::Base
end

class SupportInboundMailbox < ActionMailbox::Base
  def process
    :routed
  end
end

class IngressAuthenticator
  def initialize(token)
    @token = token.to_s
  end

  def authenticate(value)
    provided = value.to_s
    @token.bytesize == provided.bytesize && ActiveSupport::SecurityUtils.secure_compare(@token, provided)
  end
end

class SupportMailbox
  def initialize(aliases:, eligible_senders:)
    @aliases = aliases
    @eligible_senders = eligible_senders
  end

  def process(message)
    return { status: :rejected } unless authorized_envelope?(message)

    id = message.fetch(:message_id)
    tenant_id = message.fetch(:tenant_id)
    ProcessedInboundMessage.create!(message_id: id, tenant_id: tenant_id)
    { status: :processed, tenant_id: tenant_id }
  rescue ActiveRecord::RecordNotUnique
    { status: :duplicate }
  rescue KeyError
    { status: :quarantined }
  end

  def route(recipient)
    @aliases.include?(recipient) ? :support : :backstop
  end

  def retain_raw_message(message, retention_days:)
    { message_id: message.fetch(:message_id), expires_at: Time.current + retention_days.days }
  end

  private

  def authorized_envelope?(message)
    @aliases.include?(message[:recipient]) && @eligible_senders.include?(message[:sender])
  end
end
