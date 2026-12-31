# Architecture for Growing Ruby and Rails Applications

How to design features, draw boundaries and keep a large Rails application easy to change. It covers module boundaries, Packwerk, engines, multi-tenancy, API versioning, splitting out a service, and adopting all of this in an established repository.

**Defaults:** Ruby 3.3+, Rails 8.1, PostgreSQL 16 or later, RSpec, API-only. This is a companion to four other files. "Handbook 12" means section 12 of `ruby-rails-handbook.md`, "Patterns 8.4" means `ruby-rails-design-patterns.md`, "PostgreSQL 18.2" means `ruby-rails-postgresql.md`, and "Production 14" means `ruby-rails-production.md`.

## Contents

1. [How to use this](#1-how-to-use-this)
2. [The core rules](#2-the-core-rules)
3. [Find your problem](#3-find-your-problem)

**Part I: Design**

4. [Design principles](#4-design-principles)
5. [From requirement to release](#5-from-requirement-to-release)
6. [Worked example: cancel and refund](#6-worked-example-cancel-and-refund)

**Part II: Structure**

7. [Module boundaries](#7-module-boundaries)
8. [Packwerk](#8-packwerk)
9. [Engines](#9-engines)
10. [Multi-tenancy](#10-multi-tenancy)
11. [API versioning](#11-api-versioning)
12. [When to split out a service](#12-when-to-split-out-a-service)
13. [Extracting a service](#13-extracting-a-service)

**Part III: Existing applications**

14. [Adopting this in an established repository](#14-adopting-this-in-an-established-repository)
15. [Recording decisions](#15-recording-decisions)
16. [Reviewing, and working with AI agents](#16-reviewing-and-working-with-ai-agents)

**Appendices:** [A. What was tested](#a-what-was-tested) · [B. If you use something else](#b-if-you-use-something-else) · [C. Glossary](#c-glossary) · [D. Upkeep and credits](#d-upkeep-and-credits)

---

## 1. How to use this

| You are about to | Read |
|---|---|
| Build a feature that touches money, state or another system | 5, then 6 |
| Stop one area of the code from breaking another | 7, then 8 |
| Serve more than one customer from one database | 10 |
| Change what an API returns | 11 |
| Move something out into its own service | 12 first, then 13 |
| Apply any of this to a large existing application | 14 |

**Take the smallest step that removes today's pain.** Most applications need sections 4 to 7 and nothing else. Handbook 37 has the ladder: plain folders, then namespaces, then public methods, then Packwerk, then an engine, then a service.

## 2. The core rules

1. **Group code by what changes together,** which is a business capability, not a technical layer.
2. **Dependencies point one way.** Two modules that need each other are one module, or the line is in the wrong place.
3. **One module writes each table.** Others ask it.
4. **A module's public surface is small,** and passes ids and plain values, not records.
5. **The database holds the rules that must never break** (Handbook D1, D2).
6. **State is explicit.** Every move between states is listed, and any other move raises.
7. **Decide what happens when each step fails** before writing it. A timeout means "unknown", not "failed".
8. **Nothing leaves the process inside a transaction** (Handbook D4).
9. **Every tenant row carries its account,** and the database checks it.
10. **A published API changes only by addition.** Anything else is a new version.
11. **Do not split into services to fix a mess.** A tangle moved onto a network is still a tangle, with timeouts.
12. **In an existing application, stop it getting worse first,** then improve one module at a time.

## 3. Find your problem

| What hurts | Likely cause | Go to |
|---|---|---|
| A change in billing breaks bookings | Modules reach into each other's records | 7, 8 |
| Nobody knows which of several classes does the job | Duplicate implementations | 14.7 |
| `User` or `Order` has hundreds of methods | Several concepts in one model | 7.1, Handbook 12.2 |
| Services call services call services | Rules are spread away from the data | Handbook 12, 7.4 |
| A customer saw another customer's data | Tenancy depends on every query remembering | 10 |
| You cannot change a response without breaking someone | No versioning contract | 11 |
| Tests are slow and need the whole application | No boundaries to test behind | 7, 14 |
| "We need microservices" | Usually one of the rows above | 12 |

---

# Part I: Design

## 4. Design principles

**Decide the hard-to-reverse things slowly, and the rest quickly.** A method name can change tomorrow. A table's owner, a tenancy key, a public API response or a service split takes months to undo. Spend the design time there.

| Principle | In practice | Test for it |
|---|---|---|
| **Cohesion** | Things that change for the same reason live together | One business change touches one module |
| **Low coupling** | A module knows another's public methods and nothing else | You can rewrite its insides without editing callers |
| **Direction** | Details depend on policy: delivery → domain → foundation | No cycles |
| **Ownership** | Each table, rule and calculation has one home | You can name it |
| **Invariants first** | Write what must always be true, then pick who enforces it | Constraint, lock or unique index, not hope |
| **Explicit state** | A transition table, not four boolean columns | Illegal moves raise |
| **Side effects last** | Commit, then call out; make the call safe to repeat | Kill the process between any two lines and nothing is lost |
| **Deferred generality** | Build for the case you have | A second user of an abstraction exists, not "might" |

**Where a principle and simplicity disagree,** use the gate in Handbook 2: if removing a layer makes the main path easier to follow, remove it.

## 5. From requirement to release

Eight steps. For a small change they take minutes and live in the pull request description. For a large one, write them down before the code (the template is below).

| Step | Question | You produce |
|---|---|---|
| 1. Requirement | Who needs what, and what is not included? | Three sentences and the open questions |
| 2. Invariants | What must never happen? | A short list, each with its enforcer |
| 3. Boundaries | Which module owns it, and whom does it ask? | Module names and public method names |
| 4. Data | What is stored, and which constraints hold? | Migrations |
| 5. State | What states exist, and which moves are legal? | A transition table |
| 6. Failure | What if each step fails, repeats or races? | A failure table |
| 7. Tests | Which examples prove steps 2, 5 and 6? | Spec names, before the code |
| 8. Rollout | How is it switched on, watched and switched off? | Flag, metric, way back |

**Questions that change a design.** Ask them before step 3:

- Can this happen twice? From whom: a person clicking, a client retrying, a job, a webhook?
- What do we do when the other system does not answer?
- Which value counts: the one when the order was placed, or the one now?
- Who may see and do this, and for which account?
- How many rows will this touch in a year?
- How do we undo it on a bad day?

**Design note.** One page, committed with the code:

```markdown
# <Feature>

## Requirement
<Who needs what, and why. What is out of scope.>

## Must never happen
- <invariant>: enforced by <constraint / lock / unique index>

## Modules
<owner> exposes <methods>, asks <other module> for <methods>.

## Data and states
<tables, constraints, transition table>

## Failures
| What goes wrong | What the system does | Proof |

## Rollout
<flag, metric to watch, how to turn it off>

## Decided, and open
<choice, and the reason>. Open: <question, who answers>.
```

## 6. Worked example: cancel and refund

A booking platform that serves many accounts (think: companies renting out rooms). It continues the booking app in Handbook 26, which left refunds as a gap. The code runs and has specs (appendix A).

### 6.1 Requirement and invariants

> A customer cancels a booking. They get everything back until the account's deadline, and a share after it. The refund reaches their payment provider without anyone clicking.

**Decisions taken** (ask these, do not assume them):

- The policy at the time of **cancelling** applies. If customers were promised the policy at the time of booking, copy the two numbers onto the booking.
- A booking that has started cannot be cancelled.
- Amounts are whole cents, rounded down.
- One currency per payment: the provider refunds in the payment's currency.

| Must never happen | Enforced by |
|---|---|
| Money refunded twice | Unique `(account_id, key)`, a claim before sending, lookup instead of resend |
| Cancelled booking with no record of money owed | One transaction for both |
| One account seeing or changing another's data | Scoped queries, row-level security, composite foreign key |
| A refund sent while the feature is switched off | The switch is checked at the moment of sending |

### 6.2 Boundaries

```text
HTTP  ──>  Api::V1 / Api::V2 controllers             (delivery: the root package)
                    │
                    v
           Bookings.cancel(id)                       packs/bookings
                    │ request_refund, refund_for
                    v
           Billing ──> RefundProcessing ──> Gateway  packs/billing
                    │
                    v
           Tenancy (account, transaction, jobs)      packs/tenancy
           ApplicationRecord, ApplicationJob         packs/platform
```

Bookings asks billing to refund. Billing knows nothing about bookings: it receives a key, a payment id and an amount.

Each folder under `packs/*/app` is an autoload root, so `packs/billing/app/models/billing/refund.rb` defines `Billing::Refund`, exactly as under `app/models`:

```ruby
require_relative "boot"

require "rails"
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "action_controller/railtie"

Bundler.require(*Rails.groups)

module Slots
  class Application < Rails::Application
    config.load_defaults 8.1
    config.autoload_lib(ignore: %w[assets tasks])
    config.api_only = true

    # Each folder in packs/*/app (models, jobs, public, ...) is an autoload root, like app/models.
    Dir[root.join("packs/*/app/*")].each do |folder|
      config.autoload_paths << folder
      config.eager_load_paths << folder
    end

    # schema.rb cannot hold row-level security policies. structure.sql can.
    config.active_record.schema_format = :sql
  end
end
```

### 6.3 Data model

```ruby
class CreateAccountsRoomsBookings < ActiveRecord::Migration[8.1]
  def change
    create_table :accounts do |t|
      t.string  :name,                null: false
      t.string  :api_token_digest,    null: false, index: { unique: true }
      t.integer :refund_window_hours, null: false, default: 24
      t.integer :late_refund_percent, null: false, default: 0
      t.boolean :automatic_refunds,   null: false, default: false
      t.timestamps

      t.check_constraint "refund_window_hours >= 0", name: "accounts_refund_window"
      t.check_constraint "late_refund_percent BETWEEN 0 AND 100", name: "accounts_late_percent"
    end

    create_table :rooms do |t|
      t.references :account, null: false, foreign_key: true, index: false
      t.string :name, null: false
      t.timestamps

      t.index %i[account_id id], unique: true   # the target of the composite foreign key
      t.index %i[account_id name], unique: true # names are unique within an account
    end

    create_table :bookings do |t|
      t.references :account, null: false, foreign_key: true, index: false
      t.bigint   :room_id,     null: false
      t.datetime :starts_at,   null: false
      t.integer  :price_cents, null: false
      t.string   :currency,    null: false, default: "EUR"
      t.string   :status,      null: false, default: "confirmed"
      t.string   :payment_id,  null: false
      t.datetime :cancelled_at
      t.timestamps

      t.index %i[account_id id], unique: true
      t.index %i[account_id room_id]
      t.check_constraint "status IN ('confirmed', 'cancelled')", name: "bookings_status"
      t.check_constraint "price_cents >= 0", name: "bookings_price"
      t.check_constraint "(status = 'cancelled') = (cancelled_at IS NOT NULL)",
                         name: "bookings_cancelled_at"
    end

    # A booking cannot point at another account's room, even by mistake.
    add_foreign_key :bookings, :rooms, column: %i[account_id room_id], primary_key: %i[account_id id]
  end
end
```

```ruby
class CreateBillingRefunds < ActiveRecord::Migration[8.1]
  def change
    create_table :billing_refunds do |t|
      t.references :account, null: false, foreign_key: true, index: false
      t.string  :key,          null: false
      t.string  :payment_id,   null: false
      t.integer :amount_cents, null: false
      t.string  :status,       null: false, default: "requested"
      t.string  :provider_refund_id
      t.timestamps

      t.index %i[account_id key], unique: true
      t.index %i[account_id status updated_at]
      t.check_constraint "amount_cents > 0", name: "billing_refunds_amount"
      t.check_constraint "status IN ('requested', 'sending', 'succeeded', 'failed', 'paid_by_hand')",
                         name: "billing_refunds_status"
      t.check_constraint "(status = 'succeeded') = (provider_refund_id IS NOT NULL)",
                         name: "billing_refunds_receipt"
    end
  end
end
```

The composite foreign key `(account_id, room_id)` matters: foreign key checks skip row-level security, so without it a booking could point at another account's room.

### 6.4 States

| Record | From | May become | Note |
|---|---|---|---|
| Booking | `confirmed` | `cancelled` | |
| Refund | `requested` | `sending`, `paid_by_hand` | |
| Refund | `sending` | `succeeded`, `failed`, `paid_by_hand` | The provider may or may not have it. Only a lookup can tell |
| Refund | `failed` | `paid_by_hand` | |

`sending` is the state most designs leave out. Without it, a crash during the call looks the same as "never tried", and the retry pays twice.

### 6.5 Bookings

The public file is the module's whole surface:

```ruby
# Everything the rest of the application may ask of bookings.
module Bookings
  class NotFound < StandardError; end
  class TooLate < StandardError; end

  Summary = Data.define(:id, :status, :price_cents, :currency, :refund)

  # Safe to call twice: the second call changes nothing and returns the same summary.
  def self.cancel(id, now: Time.current)
    Cancellation.new(id, now:).call
  end
end
```

The policy is a value object with no database and no clock, so its boundary cases are cheap to test:

```ruby
module Bookings
  # A pure rule: no database, no clock of its own, whole cents, rounded down.
  CancellationPolicy = Data.define(:window_hours, :late_percent) do
    def refund_cents(price_cents:, starts_at:, now:)
      return price_cents if now <= starts_at - window_hours.hours

      price_cents * late_percent / 100
    end
  end
end
```

The workflow object (Handbook 12.3) coordinates. It locks the row, so a second request waits and then sees a finished cancellation:

```ruby
module Bookings
  # Cancels a booking and records the refund in one transaction.
  class Cancellation
    def initialize(id, now:)
      @id = id
      @now = now
    end

    def call
      booking = Tenancy.transaction { cancel_locked_booking }

      # Ask billing after the commit: a read from another module never extends a write.
      summary(booking)
    end

    private

    def cancel_locked_booking
      booking = Booking.lock.find_by(account_id: Tenancy.account_id, id: @id)
      raise NotFound, "booking #{@id}" unless booking

      cancel(booking) if booking.confirmed?
      booking
    end

    def cancel(booking)
      raise TooLate, "booking #{booking.id} has started" if booking.starts_at <= @now

      amount_cents = policy.refund_cents(price_cents: booking.price_cents,
                                         starts_at: booking.starts_at, now: @now)
      booking.cancel!(at: @now)
      return if amount_cents.zero?

      Billing.request_refund(key: booking.refund_key, payment_id: booking.payment_id, amount_cents:)
    end

    def policy
      settings = Tenancy.settings
      CancellationPolicy.new(window_hours: settings.refund_window_hours,
                             late_percent: settings.late_refund_percent)
    end

    def summary(booking)
      Summary.new(id: booking.id, status: booking.status, price_cents: booking.price_cents,
                  currency: booking.currency, refund: Billing.refund_for(booking.refund_key))
    end
  end
end
```

```ruby
module Bookings
  class Booking < ApplicationRecord
    class InvalidTransition < StandardError; end

    TRANSITIONS = { "confirmed" => %w[cancelled], "cancelled" => [] }.freeze

    enum :status, TRANSITIONS.keys.index_by(&:itself), validate: true

    def cancel!(at:)
      unless TRANSITIONS.fetch(status).include?("cancelled")
        raise InvalidTransition, "booking #{id}: #{status} -> cancelled"
      end

      update!(status: "cancelled", cancelled_at: at)
    end

    def refund_key = "booking-#{id}-cancellation"
  end
end
```

`Bookings::Room` is a three-line model on the `rooms` table.

### 6.6 Billing

```ruby
# Everything the rest of the application may ask of billing.
module Billing
  class KeyReused < StandardError; end

  RefundStatus = Data.define(:key, :status, :amount_cents)

  def self.table_name_prefix = "billing_"

  # Records that money is owed. Call it inside the transaction that creates the debt:
  # both are saved or neither is. Nothing leaves the process until after the commit.
  def self.request_refund(key:, payment_id:, amount_cents:)
    Tenancy.transaction do
      refund = Refund.create_with(payment_id:, amount_cents:)
                     .create_or_find_by!(account_id: Tenancy.account_id, key:)

      unless refund.payment_id == payment_id && refund.amount_cents == amount_cents
        raise KeyReused, "#{key} already names a different refund"
      end

      ProcessRefundJob.perform_later(refund.id) if refund.previously_new_record?
      refund.summary
    end
  end

  # Closes a refund that someone paid outside the application.
  def self.mark_paid_by_hand(key)
    Tenancy.transaction { Refund.find_by!(account_id: Tenancy.account_id, key:).mark_paid_by_hand! }
  end

  def self.refund_for(key)
    Tenancy.transaction { Refund.find_by(account_id: Tenancy.account_id, key:)&.summary }
  end
end
```

```ruby
module Billing
  class Refund < ApplicationRecord
    class InvalidTransition < StandardError; end

    # "sending" means the provider may or may not have it. Only a lookup can tell.
    TRANSITIONS = {
      "requested"    => %w[sending paid_by_hand],
      "sending"      => %w[succeeded failed paid_by_hand],
      "succeeded"    => [],
      "failed"       => %w[paid_by_hand],
      "paid_by_hand" => []
    }.freeze

    enum :status, TRANSITIONS.keys.index_by(&:itself), validate: true

    scope :unfinished, -> { where(status: %w[requested sending]) }

    # True for exactly one caller, however many workers race for it.
    def claim!
      with_lock do
        next false unless requested?

        transition_to!("sending")
      end
    end

    # Ignores a second answer for a refund that is already finished.
    def finish!(status, **attributes)
      with_lock do
        next false unless sending?

        transition_to!(status, **attributes)
      end
    end

    # A person paid it another way. It will never be sent. From "sending",
    # check at the provider first: it may already have gone.
    def mark_paid_by_hand!
      with_lock do
        next false if paid_by_hand?

        transition_to!("paid_by_hand")
      end
    end

    def transition_to!(new_status, **attributes)
      unless TRANSITIONS.fetch(status).include?(new_status)
        raise InvalidTransition, "refund #{id}: #{status} -> #{new_status}"
      end

      update!(status: new_status, **attributes)
    end

    # What this account's refund is called at the provider, which serves every account.
    def provider_reference = "#{account_id}:#{key}"

    def summary = RefundStatus.new(key:, status:, amount_cents:)
  end
end
```

```ruby
module Billing
  # Sends a refund at most once. After an unknown outcome it asks the provider;
  # it never sends blindly. No transaction is open while it talks to the provider.
  class RefundProcessing
    class Unconfirmed < StandardError; end

    def initialize(refund_id, gateway: Gateway.current)
      @refund_id = refund_id
      @gateway = gateway
    end

    def call
      return unless Tenancy.settings.automatic_refunds # rollout flag and kill switch

      refund, claimed = Tenancy.transaction do
        record = Refund.find(@refund_id)
        [ record, record.claim! ]
      end

      if claimed
        send_to_provider(refund)
      elsif refund.sending?
        confirm_with_provider(refund)
      end
    end

    private

    def send_to_provider(refund)
      receipt = @gateway.refund(reference: refund.provider_reference, payment_id: refund.payment_id,
                                amount_cents: refund.amount_cents)
      finish(refund, "succeeded", provider_refund_id: receipt.refund_id)
    rescue Gateway::Declined
      finish(refund, "failed")
    end

    def confirm_with_provider(refund)
      receipt = @gateway.lookup(refund.provider_reference)
      raise Unconfirmed, "refund #{refund.id}: the provider has no record of it" unless receipt

      finish(refund, "succeeded", provider_refund_id: receipt.refund_id)
    end

    def finish(refund, status, **attributes)
      finished = Tenancy.transaction { refund.finish!(status, **attributes) }
      return unless finished

      ActiveSupport::Notifications.instrument("refund_finished.billing",
                                              account_id: refund.account_id, key: refund.key, status:)
    end
  end
end
```

```ruby
module Billing
  # The only refund class billing knows. Adapters translate vendor errors into these.
  class Gateway
    class Error < StandardError; end
    class Unavailable < Error; end # outcome unknown: timeout, 5xx, dropped connection
    class Declined < Error; end    # the provider answered and refused

    Receipt = Data.define(:refund_id)

    def self.current
      Rails.configuration.x.refund_gateway.constantize.new
    end

    def refund(reference:, payment_id:, amount_cents:)
      raise NotImplementedError, "#{self.class}#refund"
    end

    # Returns a Receipt, or nil when the provider has no refund with this reference.
    def lookup(reference)
      raise NotImplementedError, "#{self.class}#lookup"
    end
  end
end
```

`Billing::FakeGateway` accepts everything. A real adapter translates one vendor's errors into `Unavailable` and `Declined`, and sets timeouts (Handbook 18.1).

```ruby
module Billing
  class ProcessRefundJob < ApplicationJob
    include Tenancy::Job

    retry_on Gateway::Unavailable, RefundProcessing::Unconfirmed,
             wait: :polynomially_longer, attempts: 8

    def perform(refund_id)
      RefundProcessing.new(refund_id).call
    end
  end
end
```

A job can be lost: the process dies after the commit and before the job is sent. The row is the record of what is owed, so a scheduled sweeper finds it:

```ruby
module Billing
  # Run on a schedule. Picks up refunds whose job was lost in a crash, ran out of
  # retries, or waited while automatic refunds were switched off.
  class SweepRefundsJob < ApplicationJob
    OLDER_THAN = 15.minutes

    def perform
      Tenancy.each_account do
        next unless Tenancy.settings.automatic_refunds

        Tenancy.transaction do
          Refund.unfinished.where(updated_at: ...OLDER_THAN.ago).find_each do |refund|
            Rails.logger.warn("event=refund_stale refund_id=#{refund.id} status=#{refund.status}")
            ProcessRefundJob.perform_later(refund.id)
          end
        end
      end
    end
  end
end
```

With Solid Queue, schedule it in `config/recurring.yml` (not run here):

```yaml
production:
  sweep_refunds:
    class: Billing::SweepRefundsJob
    schedule: every 5 minutes
```

And the base job, which every job inherits:

```ruby
class ApplicationJob < ActiveJob::Base
  # A job enqueued inside a transaction is sent only after it commits.
  self.enqueue_after_transaction_commit = true
end
```

`Tenancy`, which both modules use, is in 10.3.

### 6.7 What happens when it goes wrong

| What goes wrong | What happens | Proof (spec) |
|---|---|---|
| Two cancel requests at once | Row lock, plus the unique key: one refund | two real threads |
| The same request again later | Same answer, no new job | cancellation |
| The refund cannot be recorded | The booking stays confirmed | cancellation |
| An outer transaction rolls back | No job is sent | cancellation |
| The process dies before the job is sent | Refund stays `requested`; the sweeper sends it | sweeper |
| The provider times out | Stays `sending`; the retry looks it up, never resends | processing |
| The provider has no record | Stays `sending` for a person to decide | processing |
| The provider refuses | `failed`. Someone must be told | processing |
| Automatic refunds are off | Stays `requested` | processing, sweeper |
| A person pays it another way | `paid_by_hand`, and it is never sent | processing |
| Another account's booking | 404 | request |

The unique key alone keeps the two-thread spec green, even without the row lock. The lock is still needed: without it two requests work out the amount at two different moments, and at the deadline they can disagree.

**Gaps before real use:** nothing alerts on a `failed` refund or an old `sending` one (Production 5.5). A `sending` refund is looked up again on every sweep until a person checks it at the provider and closes it with `Billing.mark_paid_by_hand`. That method has no endpoint: call it from a console or an admin action with its own authorization.

### 6.8 The edge

Controllers translate HTTP and nothing else. They set the tenant and call one public method:

```ruby
module Api
  class BaseController < ApplicationController
    include ActionController::HttpAuthentication::Token::ControllerMethods

    before_action :authenticate
    around_action :for_account

    rescue_from Bookings::NotFound do
      render_error :not_found, "not_found"
    end

    rescue_from Bookings::TooLate do
      render_error :unprocessable_content, "too_late"
    end

    private

    def authenticate
      @account_id = authenticate_with_http_token { |token, _options| Tenancy.authenticate(token) }
      head :unauthorized unless @account_id
    end

    def for_account(&)
      Tenancy.with_account(@account_id, &)
    end

    def render_error(status, code)
      render json: { error: { code: } }, status:
    end
  end
end
```

```ruby
module Api
  module V2
    class CancellationsController < BaseController
      def create
        booking = Bookings.cancel(params.expect(:booking_id))
        render json: { booking: { id: booking.id, status: booking.status },
                       refund: refund_json(booking) }
      end

      private

      def refund_json(booking)
        refund = booking.refund
        return unless refund

        { status: refund.status,
          amount: { cents: refund.amount_cents, currency: booking.currency } }
      end
    end
  end
end
```

Modules announce what happened, and the delivery layer decides who listens. Billing does not know who that is:

```ruby
Rails.application.configure do
  config.x.refund_gateway =
    Rails.env.local? ? ENV.fetch("REFUND_GATEWAY", "Billing::FakeGateway") : ENV.fetch("REFUND_GATEWAY")
end

# Modules announce what happened; this file decides who listens.
ActiveSupport::Notifications.subscribe("refund_finished.billing") do |event|
  Rails.logger.info(event.payload.map { |key, value| "#{key}=#{value}" }.prepend("event=refund_finished").join(" "))
end
```

### 6.9 Tests

| Level | What it proves here |
|---|---|
| Value object | The deadline to the second, rounding |
| Module (through `Bookings.cancel`) | Invariants: one refund, all or nothing, isolation |
| Processing, with a doubled gateway | Every provider outcome; no transaction open during the call |
| Request | Status codes and the exact response shape |
| Two real threads | The race |

Worth copying:

```ruby
  it "sends the refund with a reference that is unique across accounts" do
    allow(gateway).to receive(:refund).and_return(receipt)

    process

    expect(gateway).to have_received(:refund)
      .with(reference: "#{account.id}:#{refund.key}", payment_id: "pay_1", amount_cents: 500)
    expect(status).to eq("succeeded")
  end

  it "has no transaction of its own open while it calls the provider" do
    outside = ApplicationRecord.lease_connection.open_transactions
    during = nil
    allow(gateway).to receive(:refund) do
      during = ApplicationRecord.lease_connection.open_transactions
      receipt
    end

    process

    expect(during).to eq(outside)
  end

  it "asks the provider after a timeout, and never sends twice" do
    allow(gateway).to receive(:refund).and_raise(Billing::Gateway::Unavailable)
    allow(gateway).to receive(:lookup).and_return(receipt)

    expect { process }.to raise_error(Billing::Gateway::Unavailable)
    expect(status).to eq("sending")

    process

    expect(gateway).to have_received(:refund).once
    expect(status).to eq("succeeded")
  end
```

```ruby
require "rails_helper"

# Real threads need real commits, so this file cannot use transactional tests.
RSpec.describe Bookings, ".cancel from two requests at once" do
  self.use_transactional_tests = false

  after do
    ApplicationRecord.lease_connection.execute("TRUNCATE accounts CASCADE")
  end

  it "records one refund" do
    account = create_account
    booking = create_booking(account)
    gate = Concurrent::CyclicBarrier.new(2)

    results = Array.new(2) do
      Thread.new do
        Rails.application.executor.wrap do
          gate.wait
          Tenancy.with_account(account.id) { described_class.cancel(booking.id) }
        end
      end
    end.map(&:value)

    expect(results.map(&:status)).to eq(%w[cancelled cancelled])
    expect(as(account) { Billing::Refund.count }).to eq(1)
  end
end
```

### 6.10 Rollout and way back

1. **Deploy the migrations first.** They only add tables, so old code keeps running (Handbook D3).
2. **Deploy the code with `automatic_refunds` off** for every account. Cancellations work, and refunds collect as `requested`. If you pay one by hand meanwhile, close it with `Billing.mark_paid_by_hand(key)`, or it will be paid twice later.
3. **Before switching an account on, check its `requested` refunds.** The sweeper sends all of them.
4. **Turn on one account.** Watch `failed`, old `sending`, and the refund job's errors.
5. **Turn on the rest.**
6. **Way back:** turn the switch off. No deploy, and nothing is lost.

---

# Part II: Structure

## 7. Module boundaries

A module is a part of the application with a name from the business, a small public surface, and data that only it writes.

### 7.1 Finding them

Look for evidence, not for a diagram that looks tidy:

- **Words.** Finance says "refund", operations says "booking". Different people, different modules.
- **Change history.** Files that change in the same commits belong together.
- **Transactions.** Rows that must be saved together usually have one owner.
- **Lifecycles.** A thing with its own states (a refund) is a concept of its own, even if it starts as a column.

This lists the files that changed most in six months, the usual place where boundaries are missing:

```bash
git log --since="6 months ago" --name-only --pretty=format: -- app packs \
  | grep . | sort | uniq -c | sort -rn | head -20
```

### 7.2 Rules

| Rule | Avoid | Prefer |
|---|---|---|
| Public methods only | `Billing::Refund.where(...)` from bookings | `Billing.refund_for(key)` |
| Ids and values cross the line | Returning an Active Record object | Returning a `Data` |
| One writer per table | `refund.update!` from a controller | A billing method that does it |
| No associations across modules | `belongs_to :refund, class_name: "Billing::Refund"` | Store the id or a key, and ask |
| No callbacks across modules | A booking callback that creates a refund | A visible call in the workflow |

**Cross-module reads cost something.** Without associations, a list of 100 bookings with refund status needs a public method that takes 100 keys, not 100 calls. Add that method when the list exists (Handbook 15.1).

**Joins across modules** for reports are a reasonable exception. Put them in one query object, mark it as a report, and keep it read-only (Handbook 15.5).

### 7.3 How modules talk

| Need | Use | Cost |
|---|---|---|
| An answer now | Call the public method | Caller depends on callee |
| Both saved or neither | Call inside one transaction | Must change before a service split |
| Work later | A job owned by the callee | Delay |
| Lower module must tell higher one | An event or notification; the delivery layer subscribes | The call path is less visible |
| Must not be lost, or leaves the app | Outbox (Handbook 34) | A table and a relay |

`ActiveSupport::Notifications`, used in 6.6 and 6.8, runs subscribers in the same thread, and is lost if the process dies. Use it for logs and metrics. Use a row for anything that must happen.

### 7.4 Signs that a line is wrong

- Every feature needs changes on both sides.
- Two modules want to call each other.
- A module is only pass-through methods.
- A "shared" or "common" module grows every week.
- There are more service classes than models, or several classes for one rule (Handbook 37).

Moving a line while it is all one application is a few pull requests. Moving it between services is a project. Keep it cheap until it settles.

## 8. Packwerk

[Packwerk](https://github.com/Shopify/packwerk) is a static checker. A folder with a `package.yml` is a package, and Packwerk reports constant references that the package did not declare. Tested with Packwerk 3.4.0.

### 8.1 Setup

```ruby
group :development, :test do
  gem "packwerk", "~> 3.2", require: false
  gem "packwerk-extensions", "~> 0.4", require: false
end
```

```bash
bundle install
bundle binstub packwerk
bin/packwerk init      # writes packwerk.yml and the root package.yml
bin/packwerk validate  # configuration is sound, and there are no cycles
bin/packwerk check     # no new violations
```

[packwerk-extensions](https://github.com/rubyatscale/packwerk-extensions) adds privacy (only `app/public` may be used from outside) and layers (a package may not depend on a higher layer):

```yaml
# Adds the privacy and layer checkers to Packwerk.
require:
  - packwerk-extensions

exclude:
  - "{bin,node_modules,script,tmp,vendor}/**/*"
  - "spec/**/*" # specs set up records directly

# Listed from highest to lowest. A package may depend only on its own layer or a lower one.
layers:
  - delivery
  - domain
  - foundation
```

```yaml
# package.yml (the root)
# The root package is delivery and wiring: controllers, routes, initializers.
enforce_dependencies: true
enforce_layers: true
layer: delivery
dependencies:
  - packs/bookings
  - packs/platform
  - packs/tenancy
```

```yaml
# packs/billing/package.yml
enforce_dependencies: true
enforce_layers: true
enforce_privacy: true
layer: domain
dependencies:
  - packs/platform
  - packs/tenancy
```

```yaml
# packs/bookings/package.yml
enforce_dependencies: true
enforce_layers: true
enforce_privacy: true
layer: domain
dependencies:
  - packs/billing
  - packs/platform
  - packs/tenancy
```

### 8.2 What a violation looks like

From a deliberate mistake in the sample:

```text
packs/billing/app/models/billing/peek.rb:3:18
Privacy violation: '::Bookings::Booking' is private to 'packs/bookings' but referenced from 'packs/billing'.

packs/billing/app/models/billing/peek.rb:3:18
Dependency violation: ::Bookings::Booking belongs to 'packs/bookings', but 'packs/billing' does not specify a dependency on 'packs/bookings'.
```

Fix it in this order: is the code in the right package? Is there already a public method? Should there be one? Is the new dependency really wanted? Only then record it.

### 8.3 Living with violations

```bash
bin/packwerk update-todo   # records current violations in package_todo.yml files
```

`check` then passes, and only new ones fail. The todo files are your list of debt.

- **`update-todo` can also hide a new violation** that someone records instead of fixing. Review changes to `package_todo.yml`, or use the ratchet in 14.5.
- **`enforce_dependencies: strict`** makes `update-todo` refuse to record new ones. Use it for packages you have cleaned.
- **A fully fixed package may not be reported as stale** by `check`. In testing, a todo file whose package had no other violations stayed silent until `update-todo` removed it.

### 8.4 What it catches, and what it does not

| Caught | Not caught |
|---|---|
| `Billing::Refund.find` | `"Billing::Refund".constantize` |
| `class_name: "Billing::Refund"` on an association | Method calls on an object you were handed |
| References from engines inside the repository | Shared tables, raw SQL, routes, fixtures |

Zero violations does not mean the module works alone. Shopify, which wrote Packwerk, calls it ["a sharp knife"](https://shopify.engineering/a-packwerk-retrospective): it shows where the code contradicts your layout, but it cannot choose the layout. They also removed the privacy checks from Packwerk itself in version 3.0, because they turned a dependency checker into an API design tool. Treat `enforce_privacy` as a help, not as proof of a good API.

### 8.5 Two traps

- **Base classes left in the root.** If `ApplicationRecord` stays in `app/models`, every package depends on the root, and the root depends on the packages. `validate` reports the cycle. Put base classes in a package that depends on nothing (`packs/platform`).
- **Specs.** A spec that builds records directly breaks privacy by design. Exclude `spec/**/*`, or give each module public test helpers. The sample excludes them.

## 9. Engines

An engine is a small Rails application inside your application, with its own namespace, routes and migrations.

| Choose | When |
|---|---|
| Namespace folder | You want order |
| Package | You want the boundary checked |
| Engine | The part needs its own routes and migrations, or a second application will use it, and it knows **nothing** about the host |

An engine is a poor fit for your core domain. Core models refer to each other, and an engine that reaches back into the host has all the cost and none of the separation.

### 9.1 Creating one

```bash
bin/rails plugin new engines/webhooks --mountable --api -d postgresql
```

`--mountable` gives an isolated namespace and a dummy application for testing. `isolate_namespace` namespaces controllers and models and prefixes tables: `Webhooks::Event` uses `webhooks_events`.

```ruby
# Gemfile
gem "webhooks", path: "engines/webhooks"

# config/routes.rb
mount Webhooks::Engine, at: "/webhooks"
```

```bash
bin/rails webhooks:install:migrations   # copies the engine's migrations into the host
bin/rails db:migrate
```

### 9.2 The example: a webhook inbox

It receives signed webhooks, stores each once, and calls a handler the host names.

```ruby
require "webhooks/version"
require "webhooks/engine"

# The engine's whole public surface: two settings the host application gives it.
module Webhooks
  # Provider name => signing secret.
  mattr_accessor :secrets, default: {}

  # A class name, not a class: nothing is loaded at boot, and reloading keeps working.
  mattr_accessor :handler

  def self.handler_class = handler.constantize
end
```

```ruby
module Webhooks
  class Engine < ::Rails::Engine
    isolate_namespace Webhooks
    config.generators.api_only = true
  end
end
```

```ruby
Webhooks::Engine.routes.draw do
  post ":provider", to: "events#create"
end
```

```ruby
module Webhooks
  class EventsController < ApplicationController
    MAX_BYTES = 64.kilobytes

    def create
      provider = request.path_parameters[:provider]
      secret = Webhooks.secrets[provider]
      return head :not_found if secret.blank?

      body = request.raw_post
      return head :content_too_large if body.bytesize > MAX_BYTES
      return head :unauthorized unless signed?(body, secret)

      payload = JSON.parse(body)
      external_id = payload["id"] if payload.is_a?(Hash)
      return head :bad_request unless external_id.is_a?(String) && external_id.present?

      Event.receive!(provider:, external_id:, payload:)
      head :ok
    end

    private

    # Check your provider's documentation: header names and signed content differ.
    def signed?(body, secret)
      expected = OpenSSL::HMAC.hexdigest("SHA256", secret, body)

      ActiveSupport::SecurityUtils.secure_compare(expected, request.headers["X-Webhook-Signature"].to_s)
    end
  end
end
```

`Webhooks::ApplicationController` inherits `ActionController::API`, not the host's controller.

```ruby
module Webhooks
  class Event < ApplicationRecord
    # One row for each provider and id. A redelivery adds nothing.
    def self.receive!(provider:, external_id:, payload:)
      event = create_or_find_by!(provider:, external_id:) { |record| record.payload = payload }
      ProcessEventJob.perform_later(event.id) unless event.processed_at
      event
    end
  end
end
```

```ruby
module Webhooks
  class ProcessEventJob < ApplicationJob
    # The host's handler must be safe to run twice: a crash between the call
    # and the update runs it again.
    def perform(event_id)
      event = Event.find(event_id)
      return if event.processed_at

      Webhooks.handler_class.call(event)
      event.update!(processed_at: Time.current)
    end
  end
end
```

```ruby
class CreateWebhooksEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :webhooks_events do |t|
      t.string   :provider,    null: false
      t.string   :external_id, null: false
      t.jsonb    :payload,     null: false
      t.datetime :processed_at
      t.timestamps

      t.index %i[provider external_id], unique: true
    end
  end
end
```

The host gives it the two settings:

```ruby
# Development and test get a default. Staging and production do not boot without the secret.
secret = Rails.env.local? ? ENV.fetch("PAYMENTS_WEBHOOK_SECRET", "local-secret") : ENV.fetch("PAYMENTS_WEBHOOK_SECRET")

Webhooks.secrets = { "payments" => secret }
Webhooks.handler = "PaymentWebhookHandler"
```

```ruby
class PaymentWebhookHandler
  # Must be safe to run twice.
  def self.call(event)
    Rails.logger.info("event=payment_webhook external_id=#{event.external_id}")
  end
end
```

The signature scheme here is the sample's own. Your provider documents its header, the signed content and any timestamp check. Follow that.

### 9.3 Rules for engines

- **The host calls in; the engine calls out only through settings it declares.** Never name a host class inside an engine.
- **Pass class names as strings.** A class stored at boot goes stale on reload.
- **Depend downward.** Give the engine a `package.yml` with no dependencies, and Packwerk will tell you when it reaches back.
- **Test it.** The specs for this engine run in the host. An engine that a second application uses needs its own specs against its dummy application.

## 10. Multi-tenancy

### 10.1 Choose the model

| Model | Isolation | Cost | Use when |
|---|---|---|---|
| **Shared tables with `account_id`** | By queries and the database's rules | Lowest | Default |
| Schema per account | Better | Migrations run once per account; many schemas strain tools and backups | Rarely worth it |
| Database per account or per shard | Strongest, and limits one account's load | Routing, migrations and reports across databases are your work | A contract, the law or size demands it |

**Start with shared tables.** The rest of this section does that with four layers, so one mistake is not a leak.

| Layer | Stops |
|---|---|
| 1. Load through the account (Handbook X1) | The ordinary bug |
| 2. `account_id` in every unique index and foreign key | Cross-account references and leaks through "already taken" |
| 3. Row-level security | A query that forgot |
| 4. A spec with two accounts | All of the above coming back |

Do not rely on `default_scope`. It is silently dropped by `unscoped`, it changes how new records are built, and raw SQL never sees it.

### 10.2 Row-level security

```ruby
class IsolateAccounts < ActiveRecord::Migration[8.1]
  TABLES = %w[rooms bookings billing_refunds].freeze

  def up
    TABLES.each do |table|
      execute <<~SQL
        ALTER TABLE #{table} ENABLE ROW LEVEL SECURITY;
        ALTER TABLE #{table} FORCE ROW LEVEL SECURITY;
        CREATE POLICY account_isolation ON #{table}
          USING (account_id = NULLIF(current_setting('app.account_id', true), '')::bigint);
      SQL
    end
  end

  def down
    TABLES.each do |table|
      execute <<~SQL
        DROP POLICY account_isolation ON #{table};
        ALTER TABLE #{table} NO FORCE ROW LEVEL SECURITY;
        ALTER TABLE #{table} DISABLE ROW LEVEL SECURITY;
      SQL
    end
  end
end
```

The `accounts` table has no policy: you must find the account before you can set it.

**Four things that silently turn it off or around.** The first three were checked here:

| Trap | What happens | Fix |
|---|---|---|
| The app connects as a superuser or a role with `BYPASSRLS` | Policies are ignored | Give the app an ordinary role, and test with it |
| No `FORCE`, and the app's role owns the table | Policies are ignored | `FORCE ROW LEVEL SECURITY` |
| `schema.rb` | It cannot hold policies, so a new database has none | `config.active_record.schema_format = :sql` |
| Unique and foreign key checks | They skip policies | Put `account_id` in them ([PostgreSQL docs](https://www.postgresql.org/docs/current/ddl-rowsecurity.html)) |

### 10.3 One place that knows about tenancy

```ruby
# The tenant for the current unit of work, and the only code that talks to row-level security.
module Tenancy
  class Missing < StandardError; end
  class Mismatch < StandardError; end

  Settings = Data.define(:account_id, :refund_window_hours, :late_refund_percent, :automatic_refunds)

  class << self
    # Says which account this unit of work belongs to. It does not touch the database.
    def with_account(id, &block)
      raise Missing, "no account id" if id.nil?

      current = Current.account_id
      raise Mismatch, "working for account #{current}, asked for #{id}" if current && current != id

      Current.set(account_id: id, &block)
    end

    def account_id
      Current.account_id || raise(Missing, "no account set for this unit of work")
    end

    def account_id_or_nil
      Current.account_id
    end

    # A short transaction in which row-level security lets through this account's rows only.
    # Never call another service inside it.
    def transaction
      id = account_id
      ApplicationRecord.transaction(requires_new: true) do
        previous = database_setting
        apply(id.to_s)
        begin
          yield
        ensure
          # A failed statement rolls the setting back by itself, and no more SQL can run.
          apply(previous) unless failed_transaction?
        end
      end
    end

    def settings
      account = Account.find(account_id)
      Settings.new(account_id: account.id, refund_window_hours: account.refund_window_hours,
                   late_refund_percent: account.late_refund_percent,
                   automatic_refunds: account.automatic_refunds)
    end

    def authenticate(token)
      Account.where(api_token_digest: digest(token)).pick(:id)
    end

    def digest(token)
      OpenSSL::Digest::SHA256.hexdigest(token)
    end

    def each_account
      Account.in_batches.each do |batch|
        batch.ids.each { |id| with_account(id) { yield id } }
      end
    end

    private

    def database_setting
      ApplicationRecord.with_connection do |connection|
        connection.execute("SELECT current_setting('app.account_id', true)").getvalue(0, 0).to_s
      end
    end

    def apply(value)
      sql = ApplicationRecord.sanitize_sql([ "SELECT set_config('app.account_id', ?, true)", value ])

      # Use execute, which empties Rails' query cache. select_value would not, and the
      # next query could be answered with the previous account's rows.
      ApplicationRecord.with_connection { |connection| connection.execute(sql) }
    end

    def failed_transaction?
      ApplicationRecord.with_connection do |connection|
        connection.raw_connection.transaction_status == PG::PQTRANS_INERROR
      end
    end
  end
end
```

Three details matter more than they look:

- **The setting is local to a transaction** (`set_config(..., true)`), so it cannot stay on a pooled connection for the next request. This also suits a pooler in transaction mode, though that was not tested here.
- **It is restored when a block ends,** even inside an outer transaction. PostgreSQL 18.2 shows the short form; use this one where blocks can nest.
- **Switch with `execute`, never `select_value`.** Rails empties its query cache on `execute`. With `select_value`, a test here showed the second account receiving the first account's rows from the cache.

`Account` and `Current` are private to the module:

```ruby
module Tenancy
  class Current < ActiveSupport::CurrentAttributes
    attribute :account_id
  end
end
```

`ActiveSupport::CurrentAttributes` is reset around each request and job. It is the one place where ambient state is worth it: passing `account_id` through every method adds noise and one forgotten argument.

### 10.4 Jobs

A job runs later, in a process with no request. It has to carry its account.

```ruby
module Tenancy
  # Include in any job that works for one account. The account travels with the job.
  # Pass ids, not records: Rails loads record arguments before the account is set.
  module Job
    extend ActiveSupport::Concern

    included do
      attr_reader :account_id

      before_enqueue { raise Missing, "#{self.class} enqueued without an account" unless account_id }
      around_perform { |job, block| Tenancy.with_account(job.account_id, &block) }
    end

    # Read the account when the job object is built. With enqueue after commit,
    # the block that set it may be over by the time the job is sent.
    def initialize(...)
      super
      @account_id = Tenancy.account_id_or_nil
    end

    def serialize
      super.merge("account_id" => account_id)
    end

    def deserialize(data)
      super
      @account_id = data["account_id"]
    end
  end
end
```

**Pass ids to tenant jobs.** Rails turns a record argument back into a record *before* `around_perform` runs, so row-level security hides it and the job fails with `ActiveJob::DeserializationError`. A spec proves it:

```ruby
require "rails_helper"

RSpec.describe Tenancy::Job do
  let(:account) { create_account }

  before do
    stub_const("CountRoomsJob", Class.new(ApplicationJob) do
      include Tenancy::Job
      cattr_accessor :seen

      def perform(*)
        self.class.seen = Tenancy.transaction { Bookings::Room.count }
      end
    end)
    create_room(account)
  end

  it "runs for the account it was enqueued in" do
    Tenancy.with_account(account.id) { CountRoomsJob.perform_later }

    perform_enqueued_jobs

    expect(CountRoomsJob.seen).to eq(1)
  end

  it "cannot be enqueued without an account" do
    expect { CountRoomsJob.perform_later }.to raise_error(Tenancy::Missing)
  end

  it "cannot take a record, because Rails loads it before the account is set" do
    room = as(account) { Bookings::Room.sole }
    Tenancy.with_account(account.id) { CountRoomsJob.perform_later(room) }

    expect { perform_enqueued_jobs }.to raise_error(ActiveJob::DeserializationError)
  end
end
```

A job that serves every account loops and sets each one, as the sweeper in 6.6 does.

### 10.5 The other places people forget

| Place | What to do |
|---|---|
| Cache keys | Start with the account id |
| Action Cable streams | Authorize the subscription and stream per account |
| File uploads | Account in the key; check before giving a link |
| Search indexes | Filter by account inside the search layer |
| Rate limits and queues | Per account, so one cannot starve the rest |
| Logs and error reports | Tag with the account id |
| Consoles, rake tasks, exports | Wrap in `Tenancy.with_account` |
| Uniqueness validations | `uniqueness: { scope: :account_id }` plus the index |

### 10.6 When one database is not enough

Rails can route each request to a shard ([Multiple Databases guide](https://guides.rubyonrails.org/active_record_multiple_databases.html)):

```ruby
class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class
  connects_to shards: {
    default: { writing: :primary },
    two:     { writing: :primary_two }
  }
end
```

```ruby
# config/initializers/shards.rb (generate with: bin/rails g active_record:multi_db)
Rails.application.configure do
  config.active_record.shard_selector = { lock: true, class_name: "ApplicationRecord" }
  config.active_record.shard_resolver = ->(request) { ShardDirectory.shard_for(request.host) }
end
```

`ShardDirectory` is your own lookup. Here, two real databases and the selector middleware were tested with a resolver by host name: each host reached its database, and with `lock: true` an attempt to change shard inside the request raised. Jobs still set the shard themselves with `ApplicationRecord.connected_to(role: :writing, shard: ...)`.

## 11. API versioning

### 11.1 What breaks a client

| Safe | Needs a new version |
|---|---|
| A new endpoint | Removing or renaming a field |
| A new optional parameter | A new required parameter |
| A new field in a response | Changing a type, a unit or a format |
| A new error code, if clients were told to expect new ones | Changing a status code or a default |
| | A new value in a list, if clients switch on it |

**Decision:** put the version in the path (`/api/v1`). It is visible in logs, easy to route and hard to get wrong. A version in a header keeps URLs stable but is invisible when debugging; choose it only if your clients already work that way.

### 11.2 Version the edge, not the domain

```ruby
Rails.application.routes.draw do
  namespace :api do
    namespace :v1 do
      resources :bookings, only: [] do
        resource :cancellation, only: :create
      end
    end

    namespace :v2 do
      resources :bookings, only: [] do
        resource :cancellation, only: :create
      end
    end
  end

  mount Webhooks::Engine, at: "/webhooks"

  get "up" => "rails/health#show", as: :rails_health_check
end
```

v1 and v2 call the same `Bookings.cancel`. Only the shape differs. Do not copy models, services or a whole controller tree for a new version: add the controllers that differ.

```ruby
module Api
  module V1
    class CancellationsController < BaseController
      include DeprecatedEndpoint

      deprecated since: Time.utc(2027, 1, 15), sunset: Time.utc(2027, 7, 15),
                 guide: "https://api.example.com/docs/v2-migration"

      def create
        booking = Bookings.cancel(params.expect(:booking_id))
        render json: { id: booking.id, status: booking.status }
      end
    end
  end
end
```

### 11.3 Saying goodbye

`Deprecation` ([RFC 9745](https://www.rfc-editor.org/rfc/rfc9745.html)) says when the endpoint was, or will be, deprecated. `Sunset` (RFC 8594) says when it stops working, and must not be earlier.

```ruby
# Tells clients, in headers, that an endpoint is going away, and counts who still calls it.
module DeprecatedEndpoint
  extend ActiveSupport::Concern

  class_methods do
    def deprecated(since:, sunset:, guide:)
      raise ArgumentError, "sunset is before the deprecation date" if sunset < since

      # A before_action, so the headers are also sent when the action ends in an error.
      before_action do
        response.set_header("Deprecation", "@#{since.to_i}")                      # RFC 9745
        response.set_header("Sunset", sunset.httpdate)                            # RFC 8594
        response.set_header("Link", %(<#{guide}>; rel="deprecation"; type="text/html"))
        Rails.logger.info("event=deprecated_call endpoint=#{controller_path} account_id=#{@account_id}")
      end
    end
  end
end
```

The dates and the address above are placeholders.

### 11.4 Keeping the promise

A contract spec pins the published shape. Anyone who changes it has to edit a spec that says what it protects.

```ruby
  # A contract spec: it fails when anyone changes what clients of v1 receive.
  it "keeps the v1 response exactly as published" do
    cancel "v1"

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq("id" => booking.id, "status" => "cancelled")
  end

  it "tells v1 clients that the endpoint is going away" do
    cancel "v1"

    expect(response.headers["Deprecation"]).to eq("@#{Time.utc(2027, 1, 15).to_i}")
    expect(response.headers["Sunset"]).to eq("Thu, 15 Jul 2027 00:00:00 GMT")
    expect(response.headers["Link"]).to include('rel="deprecation"')
  end

  it "returns the refund in v2" do
    cancel "v2"

    expect(response.parsed_body).to eq(
      "booking" => { "id" => booking.id, "status" => "cancelled" },
      "refund" => { "status" => "requested", "amount" => { "cents" => 5_000, "currency" => "EUR" } }
    )
    expect(response.headers).not_to include("Deprecation")
  end
```

### 11.5 Retiring a version

1. Publish the new version and a migration guide.
2. Send the headers, and log who still calls (the sample logs the account).
3. Contact those who still call, well before the date.
4. After the date, answer `410 Gone` with a pointer to the guide.
5. Delete the old controllers and their specs.

Keep at most two live versions.

## 12. When to split out a service

**Decision:** stay with one application until a specific, measured need cannot be met inside it.

### 12.1 Try these first

| The pain | Cheaper answer |
|---|---|
| One endpoint needs more machines | More web processes, or route that path to its own pool of the same application |
| Jobs delay the site | Separate queues and worker processes |
| A feed consumer or heavy job needs different memory or restarts | Its own process type, same repository (Handbook 35) |
| Reports slow the database | A read replica (PostgreSQL 17.1) |
| Teams block each other's releases | Faster CI, smaller pull requests, feature flags |
| The code is tangled | Sections 7, 8 and 14 |

### 12.2 Reasons that justify it

| Reason | Evidence to have |
|---|---|
| A very different load or resource shape | Numbers showing processes and queues cannot solve it |
| It must be isolated by law or security | A requirement that names the data |
| A failure must not take the rest down | An incident, or a risk, that process isolation cannot cover |
| A separate team owns it from design to on-call | The team exists |
| It needs a different language or runtime | A library or performance need with no Ruby answer |

"The codebase is big" and "microservices are modern" are not reasons.

### 12.3 Ready to split?

All of these, or finish them first:

- [ ] The module has had no Packwerk violations for some weeks.
- [ ] No other module writes, joins or has a foreign key into its tables.
- [ ] No transaction covers both its data and the caller's.
- [ ] Every operation is safe to repeat, with a key.
- [ ] Callers can cope when it is slow or down (Production 14).
- [ ] A request can be followed across both sides by one id.
- [ ] Someone is on call for it.

### 12.4 What it costs

A method call becomes a network call that can time out with an unknown result. A transaction becomes eventual consistency. A rename becomes two deploys and a compatibility period. Local development, tests, monitoring and security all double. Price that before agreeing.

## 13. Extracting a service

The example moves billing out. It was built as a second copy of the sample app, and both sides of the switch have specs. The billing service itself is not written: the specs stand in a small TCP server for it.

### 13.1 The path

| Step | Change | Way back |
|---|---|---|
| 1 | Callers use only `Billing`'s public methods | n/a |
| 2 | Remove joins, foreign keys and shared transactions between the two | Revert |
| 3 | Put a second implementation behind the same methods | Delete it |
| 4 | Run the same contract specs against both | n/a |
| 5 | Build the service, with its own database, accepting an idempotency key | n/a |
| 6 | Switch one account | Switch it back |
| 7 | Switch the rest; let old refunds finish | Switch back |
| 8 | Delete the old code and tables | Restore from version control and backup |

### 13.2 The transaction is the hard part

In 6.5 the refund is saved in the same transaction as the cancellation. A service cannot join that transaction, and calling it inside would break rule 8. So the caller still writes a row in its own database, and a job delivers it after the commit. This is a small outbox (Handbook 34).

The public module keeps the same methods and chooses a side:

```ruby
# The same methods as before. Callers cannot tell which side does the work.
module Billing
  class KeyReused < StandardError; end
  class ClosedElsewhere < StandardError; end

  RefundStatus = Data.define(:key, :status, :amount_cents)

  def self.table_name_prefix = "billing_"

  # A key stays where it was first recorded, so switching an account over
  # (or back) can never create the same refund twice.
  def self.request_refund(key:, payment_id:, amount_cents:)
    owner = backends.find { |backend| backend.refund_for(key) } || current_backend
    owner.request_refund(key:, payment_id:, amount_cents:)
  end

  def self.mark_paid_by_hand(key)
    owner = backends.find { |backend| backend.refund_for(key) } || LocalBackend
    owner.mark_paid_by_hand(key)
  end

  def self.refund_for(key)
    backends.lazy.filter_map { |backend| backend.refund_for(key) }.first
  end

  # The service reports the final result here, through a signed webhook.
  def self.record_result(key:, status:)
    RemoteBackend.record_result(key:, status:)
  end

  def self.backends = [ LocalBackend, RemoteBackend ]

  def self.current_backend
    Tenancy.settings.billing_service ? RemoteBackend : LocalBackend
  end
  private_class_method :backends, :current_backend
end
```

```ruby
module Billing
  # Records the request in our own database, inside the caller's transaction, and
  # delivers it to the billing service after the commit. Reads never leave the process.
  module RemoteBackend
    def self.request_refund(key:, payment_id:, amount_cents:)
      Tenancy.transaction do
        request = RemoteRefund.create_with(payment_id:, amount_cents:)
                              .create_or_find_by!(account_id: Tenancy.account_id, key:)

        unless request.payment_id == payment_id && request.amount_cents == amount_cents
          raise KeyReused, "#{key} already names a different refund"
        end

        DeliverRefundJob.perform_later(request.id) if request.previously_new_record?
        request.summary
      end
    end

    # A final status is written once. A late or repeated message changes nothing.
    def self.record_result(key:, status:)
      raise ArgumentError, "not a final status: #{status}" unless %w[succeeded failed].include?(status)

      Tenancy.transaction do
        RemoteRefund.where(account_id: Tenancy.account_id, key:, status: "requested")
                    .update_all(status:, delivered_at: Time.current, updated_at: Time.current)
      end
    end

    # Only the service knows whether it has sent a refund, so close it there.
    def self.mark_paid_by_hand(key)
      raise ClosedElsewhere, "#{key} belongs to the billing service"
    end

    def self.refund_for(key)
      Tenancy.transaction { RemoteRefund.find_by(account_id: Tenancy.account_id, key:)&.summary }
    end
  end
end
```

`LocalBackend` is the old code from 6.6, moved unchanged. Reads never call the service: they read the local row. So an outage does not break cancelling. Closing a refund by hand moves to the service for new refunds, because only the service knows whether it has sent one.

```ruby
module Billing
  class DeliverRefundJob < ApplicationJob
    include Tenancy::Job

    retry_on ServiceClient::Unavailable, wait: :polynomially_longer, attempts: 8

    def perform(request_id)
      return unless Tenancy.settings.automatic_refunds # the same kill switch as before

      request = Tenancy.transaction { RemoteRefund.find(request_id) }
      return if request.delivered_at

      deliver(request)
    end

    private

    # No transaction is open during the call.
    def deliver(request)
      status = ServiceClient.new.request_refund(idempotency_key: "#{request.account_id}:#{request.key}",
                                                payment_id: request.payment_id,
                                                amount_cents: request.amount_cents)
      record(request, status)
    rescue ServiceClient::Refused => e
      Rails.logger.error("event=refund_refused request_id=#{request.id} reason=#{e.message}")
      record(request, "failed")
    end

    # The webhook can arrive before this answer. Never replace a final status.
    def record(request, status)
      Tenancy.transaction do
        request.with_lock do
          request.status = status if request.status == "requested"
          request.update!(delivered_at: Time.current)
        end
      end
    end
  end
end
```

```ruby
require "net/http"

module Billing
  # HTTP to the billing service. Every failure becomes Unavailable (try again) or Refused.
  class ServiceClient
    class Unavailable < StandardError; end
    class Refused < StandardError; end

    def initialize(base_url: Rails.configuration.x.billing_service_url,
                   token: Rails.configuration.x.billing_service_token, read_timeout: 5)
      @base = URI(base_url)
      @token = token
      @read_timeout = read_timeout
    end

    # The service must treat two requests with one Idempotency-Key as one refund.
    # That is what makes sending this again safe. Returns the refund's status.
    def request_refund(idempotency_key:, payment_id:, amount_cents:)
      request = Net::HTTP::Post.new("/v1/refunds", "Content-Type" => "application/json",
                                                   "Authorization" => "Bearer #{@token}",
                                                   "Idempotency-Key" => idempotency_key)
      request.body = { payment_id:, amount_cents: }.to_json

      parse(perform(request))
    end

    private

    def perform(request)
      Net::HTTP.start(@base.host, @base.port, use_ssl: @base.scheme == "https", open_timeout: 2,
                                              read_timeout: @read_timeout, write_timeout: 5,
                                              max_retries: 0) do |http|
        http.request(request)
      end
    rescue Timeout::Error, SystemCallError, SocketError, IOError, OpenSSL::SSL::SSLError => e
      raise Unavailable, e.class.name
    end

    def parse(response)
      case response
      when Net::HTTPSuccess then status_from(response)
      when Net::HTTPTooManyRequests, Net::HTTPServerError then raise Unavailable, "HTTP #{response.code}"
      else raise Refused, "HTTP #{response.code}"
      end
    end

    def status_from(response)
      status = JSON.parse(response.body)["status"]
      raise Unavailable, "unknown status" unless Refund.statuses.key?(status)

      status
    rescue JSON::ParserError
      raise Unavailable, "unreadable response"
    end
  end
end
```

`/v1/refunds` and the `Idempotency-Key` header are the contract of **your** new service. The safety of every retry rests on the service honoring the key, so test that on the service side.

The service reports the final result through the webhook engine of section 9:

```ruby
class PaymentWebhookHandler
  # Must be safe to run twice.
  def self.call(event)
    return log(event) unless event.provider == "billing"

    # The reference is the one we sent: "account_id:key". The signature says the service sent it back.
    account_id, key = event.payload.fetch("reference").split(":", 2)
    Tenancy.with_account(Integer(account_id)) do
      Billing.record_result(key:, status: event.payload.fetch("status"))
    end
  end

  def self.log(event)
    Rails.logger.info("event=payment_webhook external_id=#{event.external_id}")
  end
  private_class_method :log
end
```

Packwerk caught a mistake here while this was being written: the handler made the root package use `Billing`, which it had not declared.

### 13.3 One contract, two sides

```ruby
require "rails_helper"

# Both sides must pass the same examples before any account is switched over.
RSpec.shared_examples "a refund backend" do
  let(:account) { create_account }

  around { |example| Tenancy.with_account(account.id) { example.run } }

  def request(amount_cents: 500, key: "k1")
    described_class.request_refund(key:, payment_id: "pay_1", amount_cents:)
  end

  it "records a refund that can be read back" do
    request

    expect(described_class.refund_for("k1")).to have_attributes(status: "requested", amount_cents: 500)
  end

  it "records a repeated request once, and enqueues once" do
    expect { 2.times { request } }.to have_enqueued_job.exactly(:once)
  end

  it "rejects a reused key with a different amount" do
    request

    expect { request(amount_cents: 600) }.to raise_error(Billing::KeyReused)
  end

  it "answers nil for an unknown key" do
    expect(described_class.refund_for("nope")).to be_nil
  end

  it "forgets the request when the caller rolls back" do
    Tenancy.transaction do
      request
      raise ActiveRecord::Rollback
    end

    expect(described_class.refund_for("k1")).to be_nil
    expect(enqueued_jobs).to be_empty
  end
end

RSpec.describe Billing::LocalBackend do
  it_behaves_like "a refund backend"
end

RSpec.describe Billing::RemoteBackend do
  it_behaves_like "a refund backend"
end

RSpec.describe Billing, "while accounts move to the service" do
  let(:account) { create_account }

  def request(key)
    Tenancy.with_account(account.id) { Billing.request_refund(key:, payment_id: "pay_1", amount_cents: 500) }
  end

  def counts
    as(account) { [ Billing::Refund.count, Billing::RemoteRefund.count ] }
  end

  it "keeps an old key on the old side, so it cannot be refunded twice" do
    request("old")
    account.update!(billing_service: true)

    request("old")
    request("new")

    expect(counts).to eq([ 1, 1 ])
  end

  it "keeps a remote key on the service after switching back" do
    account.update!(billing_service: true)
    request("k1")
    account.update!(billing_service: false)

    request("k1")

    expect(counts).to eq([ 0, 1 ])
  end
end
```

### 13.4 What is easy to lose in the move

- **The kill switch.** The new delivery job and the sweeper must check `automatic_refunds` too, or switching an account over quietly turns the switch off.
- **The sweeper.** A lost delivery job needs the same safety net as before.
- **Old keys.** A key stays on the side that first recorded it, so no switch can pay twice.
- **Order of messages.** The result can arrive before the answer to the request. A final status is never replaced.

Not covered by the sample: the service's own code and authentication between the two, moving old rows, comparing totals on both sides (do this daily during the move), and a `billing_service` flag changed while a request is in flight.

---

# Part III: Existing applications

## 14. Adopting this in an established repository

This is the answer to "what about a large repository with many modules?" It expands Handbook 1.4.

**Decision:** do not reorganize the repository. Stop it getting worse, then improve one module at a time, in small pull requests, while features keep shipping.

### 14.1 Ground rules

- Moving code and changing behavior never share a pull request.
- The repository's conventions win over this guide's style (Handbook 1.5). Write differences in the table in Handbook 1.3.
- No rewrite and no cleanup month.
- Each pull request leaves the application releasable.

### 14.2 Step 1: a baseline

No behavior changes.

```bash
bundle exec rubocop --auto-gen-config   # records today's style offenses
bin/packwerk init                       # root package only, enforcement off
bundle exec brakeman                    # list security findings; fix high ones now
```

Add to CI (Handbook E.4). These steps were run locally, not on GitHub:

```yaml
      - run: bin/rails zeitwerk:check
      - run: bin/packwerk validate
      - run: bin/packwerk check
      - run: ruby script/boundary_ratchet.rb
```

### 14.3 Step 2: a map

Find what exists before drawing what should. Three cheap sources:

1. **Change history** (7.1): what changes most.
2. **Who writes which table.** Run the specs with this recorder:

```ruby
# Records which application files write to which tables while the specs run.
#
#   bundle exec rspec -r ./script/table_writers.rb
require "set"

module TableWriters
  WRITE = /\A\s*(?:INSERT INTO|UPDATE|DELETE FROM)\s+"?(\w+)"?/i
  SEEN = Hash.new { |hash, table| hash[table] = Set.new }

  def self.record(sql)
    table = sql[WRITE, 1]
    return unless table

    # The nearest frame that belongs to this repository. A write made by a spec is left out.
    ours = %r{\A#{Regexp.escape(Dir.pwd)}/((?:app|lib|packs|engines|spec)/[^:]+)}
    file = caller_locations.lazy.filter_map { |location| location.absolute_path.to_s[ours, 1] }.first
    SEEN[table] << file if file && !file.start_with?("spec/")
  end

  def self.report
    SEEN.sort.map { |table, files| "#{table}\n#{files.sort.map { |file| "  #{file}" }.join("\n")}" }.join("\n")
  end
end

RSpec.configure do |config|
  config.before(:suite) do
    ActiveSupport::Notifications.subscribe("sql.active_record") { |event| TableWriters.record(event.payload[:sql]) }
  end

  config.after(:suite) { puts "\nTables and the files that write them\n#{TableWriters.report}" }
end
```

```bash
bundle exec rspec -r ./script/table_writers.rb
```

On the sample it prints:

```text
billing_refunds
  packs/billing/app/models/billing/refund.rb
  packs/billing/app/public/billing.rb
bookings
  packs/bookings/app/models/bookings/booking.rb
webhooks_events
  engines/webhooks/app/jobs/webhooks/process_event_job.rb
  engines/webhooks/app/models/webhooks/event.rb
```

A table with writers in five folders is where your first boundary problem is. The list is only as complete as your specs.

3. **A scorecard,** filled in by the people who know the code:

| Module | If it breaks | Changes | Tests | Order |
|---|---|---|---|---|
| Payments | Money lost | Weekly | Partial | 1 |
| Accounts | Lock-out, leak | Monthly | Good | 2 |
| Reports | Annoyance | Weekly | Few | 3 |
| Imports | Annoyance | Never | None | Leave it |

(An illustration. Yours will differ.)

### 14.4 Step 3: draw one package around existing code

Pick the module at the top: high risk **and** often changed. Move its files with `git mv`, keeping the path below `app/...`, so class names do not change:

```text
app/models/billing/refund.rb  ->  packs/billing/app/models/billing/refund.rb   # still Billing::Refund
```

Add the autoload lines from 6.2 and the `package.yml`. A class with no namespace keeps its name too; rename later or never. Then run `bin/rails zeitwerk:check` and the full suite. Search for code that used the old file path: `require_relative`, CI filters, ownership files.

### 14.5 Step 4: turn on the ratchet

```yaml
enforce_dependencies: true
```

```bash
bin/packwerk update-todo
ruby script/boundary_ratchet.rb --update   # commit the baseline and the todo files
```

`packwerk check` rejects a new violation. The ratchet also rejects recording one quietly:

```ruby
#!/usr/bin/env ruby
# Fails when any package records more boundary violations than the committed baseline.
# `packwerk check` rejects a new violation; this also rejects quietly recording it with update-todo.
#
#   ruby script/boundary_ratchet.rb           # CI: compare
#   ruby script/boundary_ratchet.rb --update  # after fixing some: lower the baseline
require "yaml"

class BoundaryRatchet
  BASELINE = "config/boundary_baseline.yml"

  def initialize(root)
    @root = root
  end

  # package => number of (constant, violation type, file) entries in its package_todo.yml
  def current
    Dir.glob("**/package_todo.yml", base: @root).sort.to_h do |path|
      [ File.dirname(path), count(YAML.safe_load_file(File.join(@root, path)) || {}) ]
    end
  end

  def baseline
    path = File.join(@root, BASELINE)
    File.exist?(path) ? YAML.safe_load_file(path) || {} : nil
  end

  def increases(from = baseline || {})
    current.filter_map do |package, now|
      before = from.fetch(package, 0)
      "#{package}: #{before} -> #{now}" if now > before
    end
  end

  # Writes the first baseline, and afterwards only ever lowers it.
  def update!
    existing = baseline
    worse = existing ? increases(existing) : []
    return worse if worse.any?

    File.write(File.join(@root, BASELINE), current.to_yaml)
    []
  end

  private

  def count(todo)
    todo.values.flat_map(&:values).sum { |entry| entry["violations"].size * entry["files"].size }
  end
end

if $PROGRAM_NAME == __FILE__
  ratchet = BoundaryRatchet.new(Dir.pwd)
  update = ARGV.include?("--update")
  abort "No #{BoundaryRatchet::BASELINE}. Run with --update and commit it." unless update || ratchet.baseline

  worse = update ? ratchet.update! : ratchet.increases
  abort "Boundary violations went up:\n  #{worse.join("\n  ")}" if worse.any?

  puts "Boundary violations: #{ratchet.current.values.sum} (none added)"
end
```

It compares one total for each package, so fixing one violation and adding another in the same package passes. Review the todo file's diff too.

### 14.6 Step 5: improve the module, in this order

1. **Characterization specs** for what it does today (Handbook 40).
2. **Must problems:** owner scoping, hidden failures, unsafe retries, missing constraints (Handbook 2). Check existing rows before adding a constraint.
3. **Cycles** between this module and others.
4. **Writes** into its tables from outside: move them behind public methods.
5. **Reads** from outside: the same, and less urgent.
6. **Privacy:** move the public methods to `app/public`, then `enforce_privacy: true`.
7. **Strict**, when the todo file is empty.

### 14.7 Step 6: merge duplicate implementations

Large repositories often have several classes for one job: two ways to cancel, three things that reconcile. It is the most dangerous kind of mess, because a fix reaches only one of them.

1. **Find which one runs.** Log each call, and wait a full business cycle.
2. **Write down the differences** between them, with a spec for each. Some are bugs, some are rules someone needs.
3. **Choose one, behind one public method.**
4. **Move callers one at a time,** comparing results where it is safe to run both without side effects.
5. **Delete the others** and their specs.

This lists classes that nothing else mentions, as candidates:

```ruby
#!/usr/bin/env ruby
# Lists classes whose name appears in no other file. These are candidates to look at,
# never a delete list: see the notes under it.
#
#   ruby script/unreferenced.rb app/services
class Unreferenced
  SEARCHED = "{app,lib,config,packs,engines}/**/*.{rb,yml,yaml,erb,rake}"

  def initialize(root, folder)
    @root = root
    @folder = folder
  end

  def call
    sources = Dir.glob(SEARCHED, base: @root).to_h { |path| [ path, File.read(File.join(@root, path)) ] }

    Dir.glob("#{@folder}/**/*.rb", base: @root).sort.reject do |path|
      name = camelize(File.basename(path, ".rb"))
      # The class name alone, or its file name as a symbol or string: both count as a use.
      used = /\b#{name}\b|\b#{File.basename(path, ".rb")}\b/

      sources.any? { |other, text| other != path && used.match?(text) }
    end
  end

  private

  def camelize(name) = name.split("_").map(&:capitalize).join
end

puts Unreferenced.new(Dir.pwd, ARGV.fetch(0, "app/services")).call if $PROGRAM_NAME == __FILE__
```

**It is not a delete list.** It misses names built from strings, and classes used only from a database, another repository or the console. A common class name hides dead code. Follow Handbook 40 before deleting.

A safety net that nothing calls looks like working code and protects nothing (Handbook 30.6). Check the schedule file against the jobs that should be in it.

### 14.8 What not to touch

| Leave alone | Why |
|---|---|
| Code that is ugly, low risk and never changes | Changing it can only add bugs |
| Table and column names | A rename is several deploys for no behavior |
| Published API shapes | Clients depend on them (11) |
| Anything without tests, until it has characterization specs | You cannot tell whether you broke it |
| Old migrations | They have already run |
| Several modules at once | Nobody can review it |
| Tenancy changes together with a restructure | A leak and a move become impossible to tell apart |

### 14.9 A pull request plan

| PR | Content | Done when |
|---|---|---|
| 1 | RuboCop todo, Packwerk root, CI steps | CI is green with no behavior change |
| 2 | Table-writer map and scorecard in `docs/architecture.md` | The team agrees on the first module |
| 3 | Characterization specs | Main paths and failures are covered |
| 4 | `git mv` into the package, nothing else | Suite and `zeitwerk:check` pass |
| 5 | Enforcement, todo files, ratchet baseline | A new violation fails CI |
| 6 | Must fixes, one kind per PR | Each has a spec that failed before |
| 7+ | One public method, its callers moved | The todo file shrinks |

### 14.10 Knowing it works

| Watch | Should |
|---|---|
| Boundary violations (ratchet total) | Fall, never rise |
| Open Must problems | Reach zero in the module |
| Pull requests touching more than one module | Fall |
| Bugs from the module | Fall |
| Time from start to merge there | Fall |

**Stop when the next module's problems are not causing bugs or slowing changes.** A repository with three clean modules and ten untouched ones can be a success.

## 15. Recording decisions

Boundaries decay when nobody remembers why they exist. Keep one short file per decision in `docs/decisions/`:

```markdown
# 004. Billing is a package, not a service

Date: 2027-01-12
Status: accepted

## Context
Refunds changed weekly and broke cancellation twice. One team owns both.

## Decision
packs/billing with two public methods. No service.

## Consequences
Cheap to change the line. Billing deploys with everything else.
We look again if a second team takes billing over.
```

Never edit an accepted decision to mean something else. Add a new one that replaces it.

## 16. Reviewing, and working with AI agents

### 16.1 Review checklist

**Design**

- [ ] What must never happen is written down, with its enforcer.
- [ ] Each step has an answer for failure, repeat and race.
- [ ] There is a way to switch it off.

**Boundaries**

- [ ] The code is in the module that owns the data.
- [ ] Other modules are reached through public methods only.
- [ ] No new writes to another module's table.
- [ ] No new entry in `package_todo.yml` without a reason in the description.

**Tenancy**

- [ ] New tables have `account_id`, composite keys and a policy.
- [ ] Jobs carry the account and take ids.
- [ ] A spec uses two accounts.

**API**

- [ ] Changes only add, or there is a new version.
- [ ] The contract spec was not edited to make a change pass.

### 16.2 Block for AGENTS.md or CLAUDE.md

```markdown
## Architecture rules
- Before a feature that stores money or state or calls another system, write: invariants, owning module,
  transition table, failure table. Ask about anything undecided.
- Use other modules only through app/public. Pass ids and plain values.
- One module writes each table. No associations or callbacks across modules.
- Do not add to package_todo.yml to get a green build. Do not edit the ratchet baseline upward.
- No HTTP call inside a transaction. A timeout is "unknown": look up before retrying.
- New tenant tables need account_id, composite foreign keys and a row-level security policy.
- Tenant jobs include Tenancy::Job and take ids.
- Published API responses only gain fields.
- Moving code and changing behavior go in separate pull requests.
```

---

## A. What was tested

**Ran** on Ruby 3.3.6, Rails 8.1.4.1, PostgreSQL 16, rspec-rails 8.1.2, Packwerk 3.4.0 and packwerk-extensions 0.4.0:

- The sample app: 52 examples, including two real threads. After the service split: 69 examples.
- `zeitwerk:check`, `packwerk validate` and `check`, and RuboCop (Rails Omakase) on both.
- Deliberate mistakes to confirm the claims: privacy, dependency, layer and cycle violations; strict mode; a missing `FORCE`; a superuser role; a `schema.rb` dump without policies; the query cache leak.
- The ratchet and unused-class scripts have specs. The table recorder and the churn command were run.
- Shard switching with two databases.

**Not run:**

- The `recurring.yml` entry, the CI steps on GitHub, and `ShardDirectory`.
- A real payment provider, a real billing service, and PgBouncer.
- The engine's own dummy application, and using it from a second application.
- Load or performance tests.
- Adoption on a large real repository. Section 14 is a method, not a case study.

The sample app and the version after the split are in `ruby-rails-architecture-sample.zip`, next to this file.

**Sample setup.** The database role is an ordinary one: `CREATE ROLE slots LOGIN CREATEDB NOSUPERUSER NOBYPASSRLS`. Specs create their accounts and set the tenant themselves:

```ruby
module Factories
  def create_account(token: SecureRandom.hex(16), **attributes)
    Tenancy::Account.create!(name: "Acme", api_token_digest: Tenancy.digest(token), **attributes)
  end

  def as(account, &block)
    Tenancy.with_account(account.id) { Tenancy.transaction(&block) }
  end

  def create_room(account, name: SecureRandom.hex(4))
    as(account) { Bookings::Room.create!(account_id: account.id, name:) }
  end

  def create_booking(account, starts_at: 3.days.from_now, price_cents: 5_000, **attributes)
    room = create_room(account)

    as(account) do
      Bookings::Booking.create!(account_id: account.id, room_id: room.id, starts_at:, price_cents:,
                                payment_id: "pay_#{SecureRandom.hex(4)}", **attributes)
    end
  end

  def create_refund(account, status: "requested", **attributes)
    as(account) do
      Billing::Refund.create!(account_id: account.id, key: SecureRandom.hex(4), payment_id: "pay_1",
                              amount_cents: 500, status:, **attributes)
    end
  end
end
```

## B. If you use something else

| If you use | What changes |
|---|---|
| **MySQL or SQLite** | No row-level security: keep layers 1, 2 and 4 of 10.1 |
| **A server-rendered app** | Controllers and views are still delivery. Sections 11 and 13 apply only to your APIs |
| **Sidekiq without Active Job** | Carry the account in the job's arguments or middleware, and test it |
| **`packs-rails`** | It adds the `packs/*` paths for you, instead of the lines in 6.2 (not tested here) |
| **Minitest** | Every spec maps directly (Handbook E.6) |

## C. Glossary

| Term | Meaning |
|---|---|
| **Boundary** | The line a module's callers may not cross |
| **Contract spec** | A test of what callers are promised, run against every implementation |
| **Idempotency key** | A name for one operation, so repeating it has no second effect |
| **Invariant** | Something that must always be true |
| **Outbox** | A table of messages saved with the data and sent after the commit |
| **Ratchet** | A check that lets a number fall but never rise |
| **Row-level security** | PostgreSQL rules that filter rows for every query |
| **Tenant** | One customer whose data is kept apart |

## D. Upkeep and credits

Name one owner. Review at each Rails minor release and each Packwerk major release, and delete advice nobody uses.

| Version | Date | Change |
|---|---|---|
| 1.0 | 2026-12-30 | First edition |

Sources: the [Rails Guides](https://guides.rubyonrails.org/) on engines and multiple databases, the [Packwerk](https://github.com/Shopify/packwerk) and [packwerk-extensions](https://github.com/rubyatscale/packwerk-extensions) documentation, Shopify's [Packwerk retrospective](https://shopify.engineering/a-packwerk-retrospective), the [PostgreSQL documentation](https://www.postgresql.org/docs/current/ddl-rowsecurity.html), [RFC 9745](https://www.rfc-editor.org/rfc/rfc9745.html) and RFC 8594. The design process and the adoption method are common practice and judgment, not from a source.
