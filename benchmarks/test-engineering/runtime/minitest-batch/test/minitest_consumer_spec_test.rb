# frozen_string_literal: true
require "test_helper"
require "minitest/mock"

class PriceCalculator
  def initialize(subtotal:, tax_rate:); @subtotal=subtotal; @tax_rate=tax_rate; end
  def total; (@subtotal * (1 + @tax_rate)).round; end
end

class Account
  class InsufficientFunds < StandardError; end
  attr_reader :balance
  def initialize(balance:); @balance=balance; end
  def withdraw(amount)
    raise InsufficientFunds if amount > @balance
    @balance -= amount
  end
end

class MinitestConsumerSpecTest < Minitest::Test
  def test_price_calculator
    assert_equal 110, PriceCalculator.new(subtotal: 100, tax_rate: 0.1).total
  end

  def test_account_withdraw
    a = Account.new(balance: 100)
    a.withdraw(30)
    assert_equal 70, a.balance
  end

  def test_account_insufficient
    a = Account.new(balance: 10)
    assert_raises(Account::InsufficientFunds) { a.withdraw(30) }
  end
end
