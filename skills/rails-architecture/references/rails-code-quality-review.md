# Rails Code-Quality Review Checklist

_Consolidated from `rails-best-practices` into `rails-architecture`._

## Repository inspection

Inspect Rails/Ruby versions, `config/routes.rb`, controllers, models, views/helpers, migrations/schema, associations/scopes, tests, services/jobs, and `config/rails_best_practices.yml` (if present). Never apply a check mechanically without understanding the application's contract.

## Domain checks

- **Model & persistence:** missing DB indexes, risky `default_scope`, misplaced finder/query logic, duplicated traversal or model logic.
- **RESTful routes:** excessive custom actions, deep nesting, wildcard/catch-all placement.
- **Controllers / views / helpers:** business logic leakage, repetitive setup, query calls inside templates, complex helpers.
- **Migrations & seeds:** index/constraint safety, production impact, seed/application data separation.
- **Error handling / mailers / dead code:** avoid broad `rescue Exception`; multipart mailers where contracted; verify unused-method signals against reflection, routes, callbacks, and jobs before deletion.

## Modern Rails adaptation & example

Translate older checks (`before_filter`, legacy mass assignment) to current Rails APIs cleanly.

```ruby
class OrdersController < ApplicationController
  def create
    result = PlaceOrder.call(user: current_user, cart: current_cart)

    if result.success?
      redirect_to result.value, notice: t(".created")
    else
      flash.now[:alert] = result.error
      render :checkout, status: :unprocessable_entity
    end
  end
end

class PlaceOrder
  def self.call(user:, cart:) = new(user: user, cart: cart).call

  def initialize(user:, cart:)
    @user = user
    @cart = cart
  end

  def call
    order = @user.orders.create!(line_items_attributes: @cart.line_item_attributes)
    Result.success(order)
  rescue ActiveRecord::RecordInvalid => e
    Result.failure(e.record.errors.full_messages.to_sentence)
  end
end
```
