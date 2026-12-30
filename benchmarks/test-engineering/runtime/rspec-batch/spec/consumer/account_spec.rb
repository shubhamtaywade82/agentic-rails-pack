# frozen_string_literal: true
require "rspec"

class Account
  class InsufficientFunds < StandardError; end
  attr_reader :balance
  def initialize(balance:)
    @balance = balance
  end
  def withdraw(amount)
    raise InsufficientFunds if amount > @balance
    @balance -= amount
  end
end

RSpec.describe Account do
  it "withdraws successfully" do
    account = described_class.new(balance: 100)
    account.withdraw(30)
    expect(account.balance).to eq(70)
  end

  it "raises on insufficient funds" do
    account = described_class.new(balance: 10)
    expect { account.withdraw(30) }.to raise_error(Account::InsufficientFunds)
  end
end
