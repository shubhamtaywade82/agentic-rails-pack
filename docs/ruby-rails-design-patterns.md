# Design Patterns for Ruby and Rails

When a design pattern helps in Ruby and Rails, what it looks like, and when plain code is better. It covers the 22 patterns in *Dive Into Design Patterns*, plus the ones Rails apps use most.

**Defaults:** Ruby 3.3+, Rails 8.1, RSpec. This is a companion to `ruby-rails-handbook.md`; "Handbook 12.3" means section 12.3 of that file.

## Contents

1. [How to use this](#1-how-to-use-this)
2. [Do you need a pattern?](#2-do-you-need-a-pattern)
3. [Find a pattern by problem](#3-find-a-pattern-by-problem)
4. [The ideas behind the patterns](#4-the-ideas-behind-the-patterns)
5. [Creating objects](#5-creating-objects)
6. [Putting objects together](#6-putting-objects-together)
7. [Sharing work between objects](#7-sharing-work-between-objects)
8. [Patterns Rails apps use most](#8-patterns-rails-apps-use-most)
9. [From smell to pattern](#9-from-smell-to-pattern)
10. [Patterns that look alike](#10-patterns-that-look-alike)
11. [Patterns working together](#11-patterns-working-together)
12. [Removing a pattern](#12-removing-a-pattern)
13. [Testing](#13-testing)
14. [Reviewing, and working with AI agents](#14-reviewing-and-working-with-ai-agents)

**Appendices:** [A. Glossary](#a-glossary) · [B. Upkeep and credits](#b-upkeep-and-credits)

---

## 1. How to use this

**Start from your problem, not from a pattern.** Read section 2, look up the problem in section 3, then read that one entry.

Every entry has the same parts: what it is, when to use or skip it, the Ruby code, what Rails already gives you, and what goes wrong.

Each pattern has a rating for ordinary Ruby and Rails apps:

| Rating | Meaning |
|---|---|
| **Everyday** | Most apps need it. Use it when the problem appears |
| **Sometimes** | Good for a specific problem. Say in the pull request which one |
| **Rare** | Usually a sign of too much design. Look for something simpler first |
| **Built in** | Ruby or Rails already does it. Use theirs |

**About the code.** The main example of each pattern ran with specs on Ruby 3.3.6 and Rails 8.1.4. Short usage lines and "Avoid" examples were only checked for syntax. Related classes share a block here to save space; in an app, give each class its own file. The Active Record examples (`Post`, `Category`, `Document` and `Entry`) ran against PostgreSQL 16.

## 2. Do you need a pattern?

A pattern swaps one kind of complexity for another. You get flexibility and pay with more files and more jumping around. Ask, in this order:

1. **Is there a real problem today?** Not one you expect next year.
2. **Would a method, a hash or a block solve it?** In Ruby it often does.
3. **Does Rails already have it?** See the ratings in section 3.
4. **Are there two real cases now?** One case needs no pattern. Two may. Three usually do.
5. **Will a new reader understand it faster?** If not, keep the plain code.

**Ruby needs fewer patterns than Java or C#,** which most pattern books have in mind:

| Because Ruby has | You rarely need |
|---|---|
| Duck typing | Interfaces and abstract base classes |
| Blocks and lambdas | One-method strategy and command classes |
| Classes that are objects | Factory class hierarchies |
| `Enumerable` | Hand-written iterators |
| `SimpleDelegator` and `prepend` | Decorator base classes |
| Keyword arguments | Most builders |
| `Data` | Hand-written value classes |

**Name a class after its job, not its pattern.** `Shipping`, not `ShippingStrategyFactory`. Mention the pattern in a comment if it helps.

## 3. Find a pattern by problem

| Problem | Pattern | Rating | See |
|---|---|---|---|
| The class to create depends on data | Factory | Everyday | 5.1 |
| Several parts must come from the same family | Abstract Factory | Rare | 5.2 |
| An object needs many steps to create | Builder | Rare | 5.3 |
| You need a copy with small changes | Prototype | Built in | 5.4 |
| Everyone needs the same object | Singleton | Rare | 5.5 |
| A vendor's interface does not fit yours | Adapter | Everyday | 6.1 |
| Two things vary separately | Bridge | Sometimes | 6.2 |
| Parts and groups should act the same | Composite | Sometimes | 6.3 |
| Add behavior around an object | Decorator | Sometimes | 6.4 |
| A task needs several complicated parts | Facade | Everyday | 6.5 |
| Millions of equal objects fill memory | Flyweight | Rare | 6.6 |
| Control access to an object | Proxy | Sometimes | 6.7 |
| Several rules may each handle a request | Chain of Responsibility | Sometimes | 7.1 |
| An action must be queued, stored or undone | Command | Built in | 7.2 |
| Walk through a collection or remote pages | Iterator | Built in | 7.3 |
| Many objects all talk to each other | Mediator | Sometimes | 7.4 |
| Go back to an earlier state | Memento | Sometimes | 7.5 |
| Others want to know when something happens | Observer | Built in | 7.6 |
| Behavior depends on status | State | Everyday | 7.7 |
| Several ways to do the same thing | Strategy | Everyday | 7.8 |
| Same steps, different details | Template Method | Sometimes | 7.9 |
| New operations on a fixed set of types | Visitor | Rare | 7.10 |
| Business operation across models and systems | Workflow object | Everyday | 8 |
| Success or a known failure, with details | Result object | Sometimes | 8.1 |
| Display logic for one record | Presenter | Sometimes | 8.2 |
| Types share some fields and differ in others | `delegated_type` or STI | Sometimes | 8.3 |
| An outside service is down and calls pile up | Circuit breaker | Sometimes | 8.4 |
| Code outside your app adds options | Registry | Sometimes | 8.5 |
| Data passes through a list of steps | Pipeline | Sometimes | 8.6 |

The original 1994 list has one more, Interpreter. If you need a small language, use an existing parser gem.

## 4. The ideas behind the patterns

Most patterns apply one of these. If you follow the ideas, you will often write the pattern without naming it.

| Idea | In practice |
|---|---|
| **Separate what changes from what stays** | Put the part that varies in its own method, hash or class |
| **Depend on what an object does, not what it is** | Call `deliver`. Do not check the class |
| **Combine objects before you inherit** | Pass a collaborator in. Inheritance fixes the choice when you write the class |
| **Give a class one reason to change** | Pricing and PDF layout do not belong together |
| **Add a case without editing the others** | Add an entry to a table, not another `elsif` |
| **A replacement must keep the promise** | Same arguments, same kind of result, same errors |

Handbook 6.9 covers the last three as SOLID.

---

## 5. Creating objects

### 5.1 Factory

**Rating: Everyday.** One place decides which class to create.

**Use it when** the class depends on data, such as a setting, a file type or a user's choice. **Skip it when** there is only one class; `new` is enough.

```ruby
# Avoid: the same choice repeated wherever a message is sent
channel = if user.channel == "email" then Channels::Email.new
          elsif user.channel == "sms" then Channels::Sms.new
          end
channel.deliver(message)
```

```ruby
module Channels
  class Email
    def deliver(message) = "email: #{message}"
  end

  class Sms
    def deliver(message) = "sms: #{message.truncate(20)}"
  end

  ALL = { "email" => Email, "sms" => Sms }.freeze

  # Raises KeyError for an unknown name, so a typo cannot pass silently.
  def self.build(name) = ALL.fetch(name).new
end
```

- **In Ruby,** a hash of classes replaces the subclass-per-creator structure in most books.
- **Another common form** is a class method that names how the object is made: `Invoice.from_order(order)`.
- **A factory may return an object that already exists,** such as a shared connection. `new` cannot do that.
- **When code outside your app must add entries,** use a registry (8.5).
- **Goes wrong when** you call `constantize` on user input. That lets a visitor pick any class. Use a fixed hash.

### 5.2 Abstract Factory

**Rating: Rare.** One object supplies several parts that must match.

**Use it when** mixing parts would break things, such as one payment provider's gateway with another's webhook parser. **Skip it when** there is only one part; that is a plain factory.

```ruby
# Avoid: nothing stops a mixed pair, and it only fails when a webhook arrives
gateway = AcmePay::Gateway.new
parser = FakePay::WebhookParser.new
```

```ruby
# Each provider supplies parts that only work together.
class AcmePay
  def gateway = Gateway.new
  def webhook_parser = WebhookParser.new

  class Gateway
    def charge(cents) = "acme-#{cents}"
  end

  class WebhookParser
    def payment_id(payload) = payload.fetch("acme_ref")
  end
end

class FakePay
  def gateway = Gateway.new
  def webhook_parser = WebhookParser.new

  class Gateway
    def charge(cents) = "fake-#{cents}"
  end

  class WebhookParser
    def payment_id(payload) = payload.fetch("id")
  end
end
```

- Choose the family once, at boot, and pass it in.
- **Goes wrong when** a new kind of part is needed, because every family must add it.

### 5.3 Builder

**Rating: Rare.** Collects the pieces of an object step by step, then creates it complete.

**Use it when** the object holds a variable list of parts, or reads better as a small language. **Skip it when** keyword arguments with defaults do the job, which is most of the time.

```ruby
# Prefer this over a builder whenever you can
Report.new(title: "Sales", period: :monthly, currency: "INR")
```

```ruby
class Itinerary
  Stop = Data.define(:city, :nights)

  attr_reader :stops

  def self.build
    builder = Builder.new
    yield builder
    new(builder.stops)
  end

  def initialize(stops)
    raise ArgumentError, "an itinerary needs a stop" if stops.empty?

    @stops = stops.dup.freeze
  end

  def nights = stops.sum(&:nights)

  class Builder
    attr_reader :stops

    def initialize
      @stops = []
    end

    def stay(city, nights: 1)
      @stops << Stop.new(city:, nights:)
      self
    end
  end
end
```

```ruby
Itinerary.build do |trip|
  trip.stay "Pune", nights: 2
  trip.stay "Goa"
end
```

- **Rails already has it:** Active Record queries are builders. `Order.paid.recent.limit(10)` adds a piece with each call and runs at the end.
- **Goes wrong when** callers can use a half-built object. Validate when it is created, as above.

### 5.4 Prototype

**Rating: Built in.** Creates an object by copying another. Ruby has `dup` and `clone`.

**Know this:** `dup` copies only the outer object. Lists and strings inside are shared until you copy them too.

```ruby
# Avoid: both templates now share one list of sections
copy = template.dup
copy.sections << "New section"   # also changes template, unless dup is taught to copy the list
```

```ruby
class EmailTemplate
  attr_accessor :subject
  attr_reader :sections

  def initialize(subject:, sections:)
    @subject = subject
    @sections = sections
  end

  private

  # Runs for dup and clone. Without it, both copies share one array.
  def initialize_copy(source)
    super
    @sections = source.sections.map(&:dup)
  end
end
```

- **Active Record:** `record.dup` gives a new, unsaved record without the id and timestamps. It does not copy associations.
- **For changed copies of small values,** use `Data` and `with`: `price.with(currency: "INR")`.
- **A few ready-made objects can replace subclasses** that differ only in their settings. Keep them in a frozen hash and copy the one you need.
- **Goes wrong when** people use `Marshal.load(Marshal.dump(x))` to copy everything. It fails on procs and open files, and is unsafe with data from outside.

### 5.5 Singleton

**Rating: Rare.** Guarantees one instance and gives everyone access to it.

**Use it when** almost never. What people want is usually one shared object, and you can have that without the guarantee.

```ruby
# Avoid: a hidden dependency, and a value that leaks between tests and threads
class ExchangeRates
  include Singleton
  attr_accessor :rates
end
```

```ruby
# One instance is created at boot and passed in. Nothing stops a test making another.
class ExchangeRates
  def initialize(rates)
    @rates = rates.dup.freeze
  end

  def convert(amount, to:) = amount * @rates.fetch(to)
end

class PriceList
  def initialize(rates: Rails.configuration.x.exchange_rates)
    @rates = rates
  end

  def price_in(currency, amount) = @rates.convert(amount, to: currency)
end
```

```ruby
# config/initializers/exchange_rates.rb
Rails.application.config.after_initialize do
  Rails.configuration.x.exchange_rates = ExchangeRates.new("USD" => BigDecimal("0.012"))
end
```

- Freeze shared objects. A changing one is a bug waiting for two threads.
- **For per-request values** such as the current user, use `ActiveSupport::CurrentAttributes`.
- **"One instance" means one per process.** Three web servers have at least three. If there must be one in total, use the database.

---

## 6. Putting objects together

### 6.1 Adapter

**Rating: Everyday.** Wraps something you do not control, so your app sees your own words.

**Use it when** you call any outside service or a library you may replace. **Skip it when** the library is part of your foundation, such as Active Record.

```ruby
# Avoid: vendor names and errors spread through the app
response = VendorSms.new(KEY).send_message("dst" => user.phone, "txt" => text)
user.update!(last_sms_id: response["msg_uuid"])
```

```ruby
class SmsGateway
  class Error < StandardError; end
  class Unavailable < Error; end

  def initialize(client:)
    @client = client
  end

  # Our words in, our words out. Only this class knows the vendor's names.
  def deliver(to:, body:)
    response = @client.send_message("dst" => to, "txt" => body)
    response.fetch("msg_uuid")
  rescue Timeout::Error => e
    raise Unavailable, e.message
  end
end
```

- **Rails already has it:** Active Job queues, cache stores and Active Storage services are adapters.
- **Goes wrong when** the adapter returns the vendor's raw response, or lets its errors through.
- Handbook 18.1 lists what an adapter must do. Handbook 26.3 shows one for payments.

### 6.2 Bridge

**Rating: Sometimes.** Splits one class into two parts that vary separately.

**Use it when** class names start to multiply: `SalesCsv`, `SalesMarkdown`, `StockCsv`, `StockMarkdown`. **Skip it when** only one side varies; that is Strategy.

```ruby
# Avoid: one class for every pair, and the table code is copied each time
class SalesCsv; end
class SalesMarkdown; end
class StockCsv; end
class StockMarkdown; end
```

```ruby
# What the report says and how it is written change separately.
class SalesReport
  def initialize(sales, format:)
    @sales = sales
    @format = format
  end

  def render
    @format.table(%w[product total], @sales.map { |sale| [sale[:product], sale[:total]] })
  end
end

class CsvFormat
  def table(headers, rows) = [headers, *rows].map(&:to_csv).join
end

class MarkdownFormat
  def table(headers, rows)
    [headers, headers.map { "---" }, *rows].map { |row| "| #{row.join(' | ')} |" }.join("\n")
  end
end
```

Three reports and three formats now need six classes, not nine.

- **Goes wrong when** a format needs to know which report it is printing. Then the split is in the wrong place.

### 6.3 Composite

**Rating: Sometimes.** A group answers the same questions as its members.

**Use it when** the data is a tree: bundles, categories, menus, folders, nested rules. **Skip it when** groups and items really behave differently.

```ruby
# Avoid: every caller has to know about groups
total = items.sum { |item| item.is_a?(Bundle) ? item.items.sum(&:price_cents) : item.price_cents }
```

```ruby
Product = Data.define(:name, :price_cents) do
  def names = [name]
end

# A bundle holds products or other bundles, and answers the same questions.
Bundle = Data.define(:items, :discount_cents) do
  def price_cents = items.sum(&:price_cents) - discount_cents
  def names = items.flat_map(&:names)
end
```

**In a database,** a self-reference stores the tree, and a recursive query loads a whole branch at once:

```ruby
class Category < ApplicationRecord
  belongs_to :parent, class_name: "Category", optional: true
  has_many :children, class_name: "Category", foreign_key: :parent_id,
                      inverse_of: :parent, dependent: :restrict_with_exception

  validates :name, presence: true
  validate :parent_is_outside_this_branch, on: :update, if: :parent_id_changed?

  # One query, however deep the tree is.
  def self_and_descendants
    top = Category.where(id:)
    below = Category.joins("JOIN branch ON categories.parent_id = branch.id")

    Category.with_recursive(branch: [top, below]).from("branch AS categories")
  end

  private

  def parent_is_outside_this_branch
    errors.add(:parent, "cannot be inside this category") if self_and_descendants.exists?(id: parent_id)
  end
end
```

```ruby
Product.where(category_id: category.self_and_descendants.select(:id))
```

- **Settings can pass down the tree.** If an item has no value of its own, ask its parent.
- **Goes wrong when** a group contains itself, because the walk never ends. The validation above refuses that. Two moves at the same moment can still slip past it, so if people move categories often, take one lock for the whole tree.

### 6.4 Decorator

**Rating: Sometimes.** Adds behavior around an object without changing its class. The result can be wrapped again.

**Use it when** you want optional extras such as timing, limits or logging, in different combinations. **Skip it when** the behavior is always needed; put it in the class.

```ruby
# Avoid: a subclass for each combination
class TimedGateway < PaymentGateway; end
class LimitedGateway < PaymentGateway; end
class TimedLimitedGateway < PaymentGateway; end
```

```ruby
class TimedGateway < SimpleDelegator
  def charge(cents)
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    super
  ensure
    elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
    Rails.logger.info("event=charge duration_ms=#{(elapsed * 1000).round}")
  end
end

class LimitedGateway < SimpleDelegator
  MAX_CENTS = 100_000

  def charge(cents)
    raise ArgumentError, "over the limit" if cents > MAX_CENTS

    super
  end
end
```

```ruby
gateway = TimedGateway.new(LimitedGateway.new(PaymentGateway.current))
```

- **Order matters.** Above, a refused charge is still timed.
- **Two traps with `SimpleDelegator`:** `is_a?` answers for the wrapper, not the object inside. And when the inner object calls its own method, it skips the wrapper.
- **`prepend`** changes every instance of a class. Use it for a gem patch, not for optional behavior.
- **Goes wrong when** you need to take one layer out of the middle. Build the stack in one place, so you can leave a layer out instead.

### 6.5 Facade

**Rating: Everyday.** One simple method in front of several complicated parts.

**Use it when** callers repeat the same steps across several objects. **Skip it when** it would only pass calls through.

```ruby
# Avoid: every caller repeats the steps, in the right order
origin = geocoder.locate(from)
destination = geocoder.locate(to)
km = router.distance_km(origin, destination)
price = tariff.price_cents(km)
```

```ruby
class DeliveryQuote
  def initialize(geocoder:, router:, tariff:)
    @geocoder = geocoder
    @router = router
    @tariff = tariff
  end

  # Callers ask one question. They never see coordinates, routes or tariffs.
  def price_cents(from:, to:)
    origin, destination = [from, to].map { |address| @geocoder.locate(address) }
    @tariff.price_cents(@router.distance_km(origin, destination))
  end
end
```

- Keep a way to reach the parts for the rare caller who needs them.
- A facade that also decides and saves things is a workflow object (section 8).
- **Goes wrong when** it collects unrelated methods and becomes `AppHelper`.

### 6.6 Flyweight

**Rating: Rare.** Many users share one unchanging object.

**Use it when** you have measured a memory problem caused by many equal objects.

```ruby
# Avoid: a million prices, each with its own copy of the same facts
Price.new(cents: 500, currency_code: "INR", currency_decimals: 2)
```

```ruby
class Currency
  attr_reader :code, :decimals

  def initialize(code, decimals)
    @code = code
    @decimals = decimals
    freeze
  end

  ALL = [new("INR", 2), new("USD", 2), new("JPY", 0)].index_by(&:code).freeze
  private_class_method :new

  # A million prices in rupees share one object.
  def self.[](code) = ALL.fetch(code)
end
```

- **Ruby already does it** for symbols, small integers and frozen string literals.
- **More useful in Rails:** load fewer objects with `pluck`, `select` and `find_each`.
- **Goes wrong when** the shared object can change. Freeze it.
- Only what is the same for everyone goes in the shared object. The amount differs, so it stays in the price.

### 6.7 Proxy

**Rating: Sometimes.** Stands in for another object, with the same methods, and controls access to it.

**Use it when** you want caching, lazy loading or a permission check, and callers should not notice.

| Kind | What it does | In Rails |
|---|---|---|
| Lazy | Creates the real object when it is first needed | Relations |
| Caching | Remembers answers | `Rails.cache.fetch` inside the proxy |
| Protecting | Checks permission first | Usually a policy object (Handbook 31) |
| Remote | Makes a far-away service look local | Usually an adapter (6.1) |
| Logging | Records each call | Usually a decorator (6.4) |

```ruby
# Avoid: each caller remembers to cache, with its own key and its own time limit
rate = Rails.cache.fetch("rate_#{currency}", expires_in: 1.hour) { source.rate(currency) }
```

```ruby
# Same interface as the real source. The caller cannot tell the difference.
class CachedRates
  def initialize(source, cache: Rails.cache)
    @source = source
    @cache = cache
  end

  def rate(currency)
    @cache.fetch(["rate", currency], expires_in: 10.minutes) { @source.rate(currency) }
  end
end
```

- **Rails already has it:** a relation such as `user.orders` stands in for the records and loads them only when needed.
- **Goes wrong when** the proxy hides something callers must know, such as a cached price that is ten minutes old. See Handbook 32.

---

## 7. Sharing work between objects

### 7.1 Chain of Responsibility

**Rating: Sometimes.** A request passes along a list of steps until one handles it.

**Use it when** the rules have an order, and you want to add or move one without touching the rest. **Skip it when** there are two rules; `if` is clearer.

```ruby
# Avoid: the order is hidden in the nesting, and adding a rule means editing all of it
if days <= 90
  if cents <= 5_000 then approve
  elsif cents <= 50_000 then ask_manager
  else ask_director
  end
else
  refuse
end
```

```ruby
class RefundApproval
  Decision = Data.define(:outcome, :reason)

  # Each step returns a decision, or nil to pass the request on.
  STEPS = [
    ->(refund) { Decision.new(:refused, "older than 90 days") if refund[:days_since_payment] > 90 },
    ->(refund) { Decision.new(:approved, "small amount") if refund[:cents] <= 5_000 },
    ->(refund) { Decision.new(:needs_manager, "medium amount") if refund[:cents] <= 50_000 }
  ].freeze

  def initialize(steps: STEPS)
    @steps = steps
  end

  def decide(refund)
    @steps.each do |step|
      decision = step.call(refund)
      return decision if decision
    end

    Decision.new(:needs_director, "large amount")
  end
end
```

- **Rails already has it:** Rack middleware and `before_action`.
- **A list is enough.** You do not need handlers that hold a link to the next one.
- **Goes wrong when** nothing handles the request and nobody notices. Always define the ending, as above.
- **Order is part of the rule.** Write a spec for it: a small refund that is too old must be refused, not approved.
- **If every step should run,** you want a pipeline (8.6).

### 7.2 Command

**Rating: Built in.** Turns an action into an object, so it can be queued, stored, repeated or undone.

**Rails already has it:** a job is a command that is saved and runs later.

```ruby
PayBookingJob.set(wait: 1.hour).perform_later(booking)
```

**Write your own when** you need undo, or a list of actions to show or replay.

```ruby
class RenameItem
  def initialize(list, index, name)
    @list = list
    @index = index
    @name = name
  end

  def call
    @previous = @list[@index]
    @list[@index] = @name
  end

  def undo
    @list[@index] = @previous
  end
end

class History
  def initialize
    @done = []
  end

  def run(command)
    command.call
    @done.push(command)
  end

  def undo = @done.pop&.undo
end
```

- For a simple "run this later" in memory, a lambda is enough.
- **Undo works in two ways.** Do the opposite action, or restore a saved copy (7.5). The copy is easier to get right and uses more memory.
- **Give a job ids or records, not large objects.** It may run much later, after the data has changed.
- **Goes wrong when** you promise undo for something that cannot be undone, such as a sent email. Offer a second action that corrects it.

### 7.3 Iterator

**Rating: Built in.** Goes through items without showing how they are stored. In Ruby, define `each` and include `Enumerable`.

**Write your own when** the items come from somewhere unusual, such as pages of an API.

```ruby
# Avoid: every caller repeats the page loop
page = 1
while page
  response = client.orders(page:)
  response[:items].each { |order| import(order) }
  page = response[:next_page]
end
```

```ruby
class RemoteOrders
  include Enumerable

  def initialize(client)
    @client = client
  end

  # Fetches a page only when the caller needs it.
  def each(&)
    return enum_for(:each) unless block_given?

    page = 1
    while page
      response = @client.orders(page:)
      response.fetch(:items).each(&)
      page = response[:next_page]
    end
  end
end
```

```ruby
RemoteOrders.new(client).lazy.select { |order| order[:paid] }.first(5)
```

- **Return an enumerator when there is no block.** Then `lazy`, `with_index` and `next` work.
- **For big tables,** use `find_each`.
- **Goes wrong when** the loop has no end. If the API always returns a next page, add a limit.

### 7.4 Mediator

**Rating: Sometimes.** Objects talk to one coordinator instead of to each other.

**Use it when** each new participant must learn about all the others. **Skip it when** only two objects are involved.

```ruby
# Avoid: each bidder must know, and call, all the others
class Bidder
  def bid(amount)
    @other_bidders.each { |other| other.outbid(amount) if other.highest_bid < amount }
  end
end
```

```ruby
# Bidders know the auction, never each other.
class Auction
  attr_reader :highest

  def initialize
    @bidders = []
  end

  def join(bidder) = @bidders << bidder

  def bid(bidder, amount)
    return false if highest && amount <= highest

    @highest = amount
    @bidders.without(bidder).each { |other| other.outbid(amount) }
    true
  end
end
```

- **You already use it:** a controller sits between the request, the models and the view. A Stimulus controller does it for the fields of a form.
- **Goes wrong when** the mediator takes over everyone's rules. It should pass messages on; the rules stay with their owners.

### 7.5 Memento

**Rating: Sometimes.** Saves a snapshot so you can go back.

**Use it when** people need undo, drafts or version history.

```ruby
# Avoid: outside code copies the parts by hand, and misses the next one you add
old_title = draft.title
old_body = draft.body
```

```ruby
class Draft
  Snapshot = Data.define(:title, :body)

  attr_accessor :title, :body

  def initialize(title: "", body: "")
    @title = title
    @body = body
  end

  def snapshot = Snapshot.new(title: title.dup.freeze, body: body.dup.freeze)

  def restore(snapshot)
    @title = snapshot.title.dup
    @body = snapshot.body.dup
  end
end
```

**In a database,** keep each old version as a row. Give `(document_id, number)` a unique index:

```ruby
class Document < ApplicationRecord
  has_many :versions, class_name: "DocumentVersion", dependent: :delete_all

  def revise!(new_body)
    with_lock do
      versions.create!(number: versions.maximum(:number).to_i + 1, body:)
      update!(body: new_body)
    end
  end

  # Going back is a new revision, so nothing in the history is lost.
  def restore!(number)
    revise!(versions.find_by!(number:).body)
  end
end

class DocumentVersion < ApplicationRecord
  belongs_to :document

  def readonly? = persisted?
end
```

- **Rails already helps** before saving, with `record.changes` and `restore_attributes`. If many models need history, consider a gem such as `paper_trail`.
- **Set a limit.** Snapshots pile up in memory or in the table, so decide how many to keep.
- **Goes wrong when** the snapshot shares strings or lists with the live object. Copy and freeze them.
- Restoring data does not undo what was sent, such as emails or payments.

### 7.6 Observer

**Rating: Built in.** Others are told when something happens, and the sender does not know who they are.

**Use it for** technical listeners: metrics, logs and tracing.

```ruby
# Avoid: the import knows about every tool that watches it
def call(rows)
  started = Time.current
  rows.each { |row| store(row) }
  StatsD.measure("import.duration", Time.current - started)
  AuditLog.write("import finished")
end
```

```ruby
class Import
  def call(rows)
    ActiveSupport::Notifications.instrument("finished.import", rows: rows.size) do
      rows.each { |row| store(row) }
    end
  end

  private

  def store(row) = row
end
```

```ruby
ActiveSupport::Notifications.subscribe("finished.import") do |event|
  StatsD.measure("import.duration", event.duration)
end
```

- **Do not use it for business steps.** Sending a receipt is part of paying, so call it where people can see it (Handbook 13.3).
- **Model callbacks are observers too,** and cause the same surprise.
- **Subscribers run at once, in the same thread.** A slow one slows the sender, so hand slow work to a job.
- **Do not rely on the order of subscribers.** If two steps must run in order, call them in order.
- **Remove temporary subscribers.** One that is left behind keeps running, and keeps its objects in memory.
- For events that must not be lost, use an outbox (Handbook 34).

### 7.7 State

**Rating: Everyday, as a table. Rare, as classes.** Behavior depends on the current status.

**Start with a table of allowed moves.** It covers most apps:

```ruby
TRANSITIONS = {
  "draft"     => %w[in_review],
  "in_review" => %w[published draft],
  "published" => []
}.freeze
```

Handbook 13.4 and 26.2 show it complete, with a lock and specs.

**Move to one class per state when** the same `case status` appears in several methods, and each state really acts differently.

```ruby
# Avoid: the same question in every method
def edit(text)
  case status
  when "draft" then update!(body: text)
  when "in_review" then raise NotAllowed
  when "published" then update!(body: "#{body}\n\nCorrection: #{text}")
  end
end
```

```ruby
class Post < ApplicationRecord
  class NotAllowed < StandardError; end

  # Refuses everything. Each state allows only what makes sense for it.
  class State
    %i[edit submit reject publish].each do |action|
      define_method(action) { |post, *| raise NotAllowed, "cannot #{action} a post that is #{post.status}" }
    end
  end

  class Draft < State
    def edit(post, text) = post.update!(body: text)
    def submit(post) = post.update!(status: "in_review")
  end

  class InReview < State
    def reject(post) = post.update!(status: "draft")
    def publish(post) = post.update!(status: "published")
  end

  class Published < State
    def edit(post, text) = post.update!(body: "#{post.body}\n\nCorrection: #{text}")
  end

  STATES = { "draft" => Draft, "in_review" => InReview, "published" => Published }.freeze

  enum :status, STATES.keys.index_by(&:itself), validate: true

  def edit(text) = in_state { |state| state.edit(self, text) }
  def submit = in_state { |state| state.submit(self) }
  def reject = in_state { |state| state.reject(self) }
  def publish = in_state { |state| state.publish(self) }

  private

  # The lock reloads the row, so two people cannot act on an old status.
  def in_state
    with_lock { yield STATES.fetch(status).new }
  end
end
```

- **The database stores a name,** and a fixed hash turns it into a class.
- **Refusing is the default.** A state that forgets an action blocks it.
- **One place changes the status.** Do not let controllers call `update!(status: ...)`.
- **Goes wrong when** a table of moves would do, and you now have six files.

### 7.8 Strategy

**Rating: Everyday.** Several ways to do one job, and the caller picks.

**Use it when** a `case` chooses between formulas, formats or providers. **Skip it when** there are two short branches in one place.

```ruby
# Avoid: a branch for each method, growing inside a larger class
def shipping_cents(method, grams)
  if method == "standard" then 500 + (grams / 1000 * 100)
  elsif method == "express" then 1_500 + (grams / 1000 * 250)
  else 0
  end
end
```

```ruby
class Shipping
  RATES = {
    "standard" => ->(grams) { 500 + (grams / 1000 * 100) },
    "express"  => ->(grams) { 1_500 + (grams / 1000 * 250) },
    "pickup"   => ->(_grams) { 0 }
  }.freeze

  def self.cost_cents(method, grams:) = RATES.fetch(method).call(grams)
end
```

- **Use a lambda** when the choice is one calculation. **Use a class** when it needs settings, several methods or its own specs.
- **Rails already has it:** cache stores and mail delivery methods are chosen in config.
- **Ruby has it everywhere:** the block you give to `sort_by` is a strategy.
- **Goes wrong when** an unknown name falls through to a default. Use `fetch`, so it raises.

### 7.9 Template Method

**Rating: Sometimes.** A parent class fixes the steps, and subclasses fill in the details.

**Use it when** several classes follow the same steps and the order must not change. **Skip it when** you can pass the differing part in; that is Strategy, and easier to test.

```ruby
# Avoid: two classes that copy the same steps and slowly drift apart
class ContactImporter
  def call(csv) = CSV.parse(csv, headers: true).each { |row| Contact.create!(row.to_h) if row["email"] }
end

class ProductImporter
  def call(json) = JSON.parse(json).each { |row| Product.create!(row) }   # forgot to skip bad rows
end
```

```ruby
class Importer
  Summary = Data.define(:imported, :skipped)

  # The steps are fixed. Subclasses fill in how to read and how to save.
  def call(source)
    valid, invalid = parse(source).partition { |row| valid?(row) }
    valid.each { |row| save(row) }
    Summary.new(imported: valid.size, skipped: invalid.size)
  end

  private

  def parse(source) = raise(NotImplementedError, "#{self.class}#parse")
  def save(row) = raise(NotImplementedError, "#{self.class}#save")
  def valid?(row) = row.values.all?(&:present?)
end

class ContactImporter < Importer
  def initialize(contacts)
    super()
    @contacts = contacts
  end

  private

  def parse(source) = CSV.parse(source, headers: true).map(&:to_h)
  def save(row) = @contacts << row
end
```

- **You already use it:** `perform` in a job and `up` and `down` in a migration are the steps you fill in.
- Keep it to one level and a few steps.
- `NotImplementedError` is not a `StandardError`, so a plain `rescue` does not catch it. Here that is useful, because it is a programming mistake.
- **Goes wrong when** a subclass must switch off a step. Then it is not the same process.

### 7.10 Visitor

**Rating: Rare.** Adds an operation to a set of types without changing them.

**Use it when** the types are stable and new operations keep coming, such as exporting document blocks to text, HTML and PDF. **Skip it when** you can add a method to each class.

In Ruby, pattern matching does this without `accept` and `visit` methods:

```ruby
# Avoid: asking for the class, with nothing to catch a new one
blocks.map { |block| block.is_a?(Heading) ? block.text.upcase : block.text }
```

```ruby
Heading = Data.define(:text)
Paragraph = Data.define(:text)
Image = Data.define(:url, :alt)

# One operation in one place, for every kind of block.
module PlainText
  def self.render(blocks)
    blocks.map do |block|
      case block
      in Heading(text:) then text.upcase
      in Paragraph(text:) then text
      in Image(alt:) then "[#{alt}]"
      end
    end.join("\n")
  end
end
```

- **An unknown type raises** `NoMatchingPatternError`, so a new type cannot be missed silently.
- **Goes wrong when** types are added often, because each one means editing every operation.

---

## 8. Patterns Rails apps use most

These are not in the classic list, but you will use them more often than most that are.

| Pattern | Use it for | Rating | See |
|---|---|---|---|
| **Workflow object** | One business operation across several models or systems. Often called a service object | Everyday | Handbook 12.3, 26.4 |
| **Value object** | Money, a date range, an address | Everyday | Handbook 6.5 |
| **Query object** | A read that is too big for a scope | Sometimes | Handbook 15.5 |
| **Form object** | One form that saves several models | Sometimes | Handbook 44 |
| **Policy object** | Who may do what | Sometimes | Handbook 31 |
| **Null object** | "Nothing" with sensible behavior, such as a guest user | Sometimes | Handbook 6.6 |
| **Concern** | One ability shared by several models | Sometimes | Handbook 13.6 |
| **Outbox** | Events that must not be lost | Sometimes | Handbook 34 |
| **Result object** | Success, or a known failure with details | Sometimes | 8.1 |
| **Presenter** | Display logic for one record | Sometimes | 8.2 |
| **Delegated types** | Records that share some fields and differ in others | Sometimes | 8.3 |
| **Circuit breaker** | Pausing calls to a service that is down | Sometimes | 8.4 |
| **Registry** | Letting gems or engines add options | Sometimes | 8.5 |
| **Pipeline** | Data that passes through a list of steps | Sometimes | 8.6 |
| **Repository** | Hiding Active Record behind your own layer | Rare | It fights Rails and loses scopes, associations and validations |

### 8.1 Result object

**Use it when** the caller must handle several expected failures differently. **Skip it when** `true` or `false`, or a record with `errors`, says enough.

```ruby
# Avoid: the caller cannot tell why it failed
return false if from == to
return false if balances.fetch(from) < cents
```

```ruby
class Transfer
  Result = Data.define(:reference, :error) do
    def success? = error.nil?
  end

  def initialize(balances)
    @balances = balances
  end

  def call(from:, to:, cents:)
    return failure(:same_account) if from == to
    return failure(:insufficient_funds) if @balances.fetch(from) < cents

    @balances[from] -= cents
    @balances[to] += cents
    Result.new(reference: SecureRandom.uuid, error: nil)
  end

  private

  def failure(error) = Result.new(reference: nil, error:)
end
```

```ruby
result = Transfer.new(balances).call(from:, to:, cents:)

case result
in { error: nil } then redirect_to root_path, notice: "Sent"
in { error: :insufficient_funds } then redirect_to top_up_path
in { error: } then redirect_to root_path, alert: error.to_s.humanize
end
```

- Use codes such as `:insufficient_funds`, not sentences.
- Bugs and outages still raise. Do not turn them into results.
- This example keeps balances in memory. With real money, use a transaction and a lock (Handbook 19).

### 8.2 Presenter

**Use it when** a view or helper is filling up with formatting for one kind of record.

```ruby
# Avoid: display details in the model, or repeated in several views
"#{booking.starts_at.in_time_zone(booking.room.time_zone).strftime('%H:%M')} to ..."
```

```ruby
class BookingPresenter < SimpleDelegator
  def time_range
    zone = room.time_zone
    [starts_at, ends_at].map { |time| time.in_time_zone(zone).strftime("%H:%M") }.join(" to ")
  end

  def price = ActiveSupport::NumberHelper.number_to_currency(price_cents / 100.0, unit: "£")
end
```

- The controller wraps the record: `@booking = BookingPresenter.new(booking)`.
- It formats. It does not query or decide.
- `form_with` and `link_to` may need the real record. Use `__getobj__`, or pass the record separately.

### 8.3 Types that share a table

Some records are the same kind of thing with different details, such as articles and videos in one feed. Rails has two ways to store them:

| | Single-table inheritance (STI) | `delegated_type` |
|---|---|---|
| Storage | One table with a `type` column | One shared table, plus one table for each type |
| Best when | The columns are nearly the same, and only behavior differs | Each type has its own columns |
| Costs | Empty columns, and `NOT NULL` is hard to use for one type | One more query or join to read the details |
| Adding a type | A new class | A new class and a new table |
| Listing all types together | Easy | Easy, from the shared table |

```ruby
# What every entry shares is in one table. What differs has its own table.
class Entry < ApplicationRecord
  delegated_type :entryable, types: %w[ArticleText Video], dependent: :destroy
  delegate :summary, to: :entryable

  validates :title, presence: true
end

class ArticleText < ApplicationRecord
  self.table_name = "articles_text"
  has_one :entry, as: :entryable, touch: true

  def summary = body.truncate(40)
end

class Video < ApplicationRecord
  has_one :entry, as: :entryable, touch: true

  def summary = "#{seconds / 60} min video"
end
```

The shared table needs `t.references :entryable, polymorphic: true, null: false, index: { unique: true }`.

```ruby
Entry.create!(title: "Tour", entryable: Video.new(seconds: 180))
Entry.includes(:entryable).order(created_at: :desc).limit(20).map(&:summary)
```

- **If only a label differs,** use an `enum`. You need no classes at all.
- **If the types are never listed together,** use separate models.
- **Goes wrong when** STI types drift apart and the table fills with columns that only one type uses. That is the time to move to `delegated_type`.
- `includes(:entryable)` matters. Without it, each entry runs its own query.

### 8.4 Circuit breaker

When a service is down, every call waits for a timeout, and soon all your threads are waiting. After several failures in a row, a circuit breaker refuses calls at once for a while, then tries again.

**Use it when** the app can do something useful without the service. **Skip it when** you have no timeout yet. Add that first, because it solves most of the problem.

```ruby
class CircuitBreaker
  class Open < StandardError; end

  def initialize(errors:, limit: 5, cool_down: 30, clock: -> { Process.clock_gettime(Process::CLOCK_MONOTONIC) })
    @errors = errors
    @limit = limit
    @cool_down = cool_down
    @clock = clock
    @lock = Mutex.new
    @failures = 0
  end

  # After the cool-down, calls are tried again. One more failure opens it at once.
  def call
    raise Open, "paused after #{@limit} failures" if open?

    result = yield
    @lock.synchronize { @failures = 0 }
    result
  rescue *@errors
    @lock.synchronize { record_failure }
    raise
  end

  private

  def open?
    @lock.synchronize { @failures >= @limit && @clock.call < @retry_at }
  end

  def record_failure
    @failures += 1
    @retry_at = @clock.call + @cool_down
  end
end
```

```ruby
# One breaker per vendor, shared by the whole process
RATES_BREAKER = CircuitBreaker.new(errors: [RatesApi::Unavailable])

def current_rate(currency)
  RATES_BREAKER.call { RatesApi.rate(currency) }
rescue CircuitBreaker::Open, RatesApi::Unavailable
  last_saved_rate(currency)
end
```

- **Count only outages.** A "card declined" or "not found" answer means the service works.
- **It is per process.** Each web server learns about the outage on its own, which is usually fine. After the pause, several threads may try at once.
- **Do not create it inside the method.** A new breaker on every call never opens.
- **Log when it opens,** and tell people what is missing or old (Handbook 30.1).
- **Goes wrong when** the fallback is a guess. For a payment, say it failed.

### 8.5 Registry

A list of named options that other code can add to, such as payment methods supplied by separate engines or gems.

**Use it when** the code that adds an option lives outside your app. **Skip it when** you own all the options; a frozen hash (5.1) is easier to read and search.

```ruby
# Avoid: a global list that anyone can change at any time
$exporters ||= {}
$exporters["csv"] = CsvExporter
```

```ruby
class Registry
  def initialize
    @items = {}
  end

  def add(name, item)
    raise ArgumentError, "#{name} is already registered" if @items.key?(name)

    @items[name] = item
  end

  def fetch(name) = @items.fetch(name)
  def names = @items.keys

  # Call at the end of boot. Later changes then raise.
  def freeze
    @items.freeze
    super
  end
end
```

- **A name used twice raises.** Otherwise the last one loaded wins, which may differ between machines.
- **Fill it at boot, then freeze it.**
- **Classes in `app/` reload in development,** so a registry can hold an old copy. Store class names as strings, or build the registry in `config.to_prepare`.

### 8.6 Pipeline

Each step takes the result of the one before.

**Use it when** the steps are independent, and you want to add, remove or reorder them. **Skip it when** three chained calls say the same: `text.strip.squeeze(" ").truncate(500)`.

```ruby
# Avoid: a new variable for each step, and one easy mistake
a = text.strip
b = a.squeeze(" ")
c = a.truncate(500)   # should be b
```

```ruby
module CommentCleaner
  STEPS = [
    ->(text) { text.strip },
    ->(text) { text.squeeze(" ") },
    ->(text) { text.gsub(/\b\d{12,19}\b/, "[number removed]") },
    ->(text) { text.truncate(500) }
  ].freeze

  # Every step runs, and each gets the result of the one before.
  def self.call(text) = STEPS.reduce(text) { |result, step| step.call(result) }
end
```

- The number rule is only an illustration. It misses numbers written with spaces, so do not rely on it for privacy.
- **Every step takes and returns the same kind of thing.** That is what makes them easy to move.
- **For one or two methods,** Ruby's `>>` joins them: `(method(:clean) >> method(:shorten)).call(text)`.
- **Goes wrong when** a step can fail and the next one must not run. Raise, or use a workflow object.

---

## 9. From smell to pattern

You rarely design a pattern in advance. You notice a smell, make small safe changes, and sometimes a pattern appears.

### 9.1 What to do about each smell

| Smell | First try | Then, if it still hurts |
|---|---|---|
| Long method | Extract methods with clear names | Workflow object |
| Large class | Extract a class around one idea | Facade over the parts |
| Long parameter list | Keyword arguments | Value object |
| The same few values travel together | Value object | |
| Plain strings and numbers that carry rules | Value object | |
| The same `case` in several places | A hash and `fetch` | Strategy, State |
| Repeated `nil` checks | Fix where the `nil` enters | Null object |
| Subclass ignores part of its parent | Pass a collaborator in | Strategy, Bridge |
| Two classes do the same job with different names | Give them the same method names | Adapter |
| One change touches many files | Move the rule to one place | Facade, Strategy |
| One class changes for many reasons | Split by reason | Bridge, Presenter |
| A method uses another object's data | Move the method there | |
| Long chains of calls | Ask the nearest object | Facade |
| A class that only passes calls on | Remove it | |
| Code for a future that never came | Delete it | |
| Copied code | Extract a method | Template Method, Strategy |
| A comment that explains what the code does | Use that comment as a method name | |
| A variable that is only sometimes set | Pass the value as an argument | Workflow object |
| Two class trees that grow together | Let one tree hold objects of the other | Bridge |
| A class with data and no behavior | Move in the methods that use the data | Value object |
| A library lacks a method you need | A small method in your own code | Adapter, Decorator |

**Sometimes the smell is fine.** Leave it when:

- a `case` is short, clear and appears once
- a wrapper is there on purpose, such as a proxy or an adapter
- removing the copy would tie together two things that change for different reasons
- a comment explains *why*, not *what*
- the cure needs more code than the smell

### 9.2 Refactorings you will use most

| Refactoring | In Ruby |
|---|---|
| Extract method, or inline it again | A private method with a clear name |
| Replace a temporary variable with a method | A small private method; memoize only if it is slow |
| Guard clauses instead of nesting | `return unless ...` at the top |
| Replace a conditional with a lookup | `HASH.fetch(key)` |
| Introduce a parameter object | `Data.define` |
| Replace a constructor with a named method | `self.from_csv(row)` |
| Replace inheritance with delegation | Pass the object in, and use `delegate` |
| Hide internal lists | Return a frozen copy, and add methods such as `add_item` |
| Replace an error code with an exception | Raise your own error class |
| Separate a question from a change | `cancellable?` and `cancel` |
| Name part of a long condition | A variable or a method ending in `?` |
| Give each value its own variable | Do not reuse `result` for three things |
| Turn a long method into its own object | Local variables become instance variables, then split it |
| Pass the whole object | `price_for(booking)`, not five of its fields |
| Remove a setter | `attr_reader` only |
| Check instead of rescue | `if hash.key?(name)`, when no other process can change it in between |
| Merge a subclass into its parent | When the two hardly differ |
| Move a method up or down | Up when all subclasses share it, down when only one uses it |
| Hide a chain, or show it again | `delegate :name, to: :owner`, until you have too many of them |
| Replace the algorithm | Compare old and new on the same input first |

**Written for other languages, and rarely needed in Ruby:** extract interface, encapsulate field, and self-encapsulate field.

**Two traps:**

- **Naming part of a condition can change what runs.** In `ready? && expensive_check?`, the second part is skipped when the first is false. Put both in variables and both always run. Use methods instead.
- **A method called twice runs twice.** Before you replace a variable with a method, check that it is cheap and always gives the same answer.

**The safe order for any refactoring:** write specs for today's behavior, add the new code beside the old, move callers one at a time, run the specs after each move, then delete the old code.

### 9.3 A worked example: `if` chain to Strategy

**Step 0. The starting point.** It works, but each new shipping method makes it longer.

```ruby
class LegacyShipping
  def self.cost_cents(method, grams:)
    if method == "standard"
      500 + (grams / 1000 * 100)
    elsif method == "express"
      1_500 + (grams / 1000 * 250)
    else
      0
    end
  end
end
```

**Step 1. Write down what it does today.** Try every method with several weights, including zero and just below a boundary. Keep this spec; it protects the next steps.

**Step 2. Turn the conditions into data,** and keep the method's name and arguments. That gives the `Shipping` class in 7.8.

**Step 3. Compare old and new.**

```ruby
require "rails_helper"

RSpec.describe Shipping do
  it "costs the same as the code it replaces" do
    %w[standard express pickup].product([0, 999, 1000, 2500, 30_000]).each do |method, grams|
      expect(described_class.cost_cents(method, grams:)).to eq(LegacyShipping.cost_cents(method, grams:))
    end
  end

  it "refuses a method it does not know, which the old code shipped for free" do
    expect(LegacyShipping.cost_cents("exprss", grams: 1)).to eq(0)
    expect { described_class.cost_cents("exprss", grams: 1) }.to raise_error(KeyError)
  end
end
```

**Step 4. Look at what changed.** The comparison exposed a real bug: the old `else` shipped any misspelled method for free. The new code raises. Fix that in its own commit, because it changes behavior.

**Step 5. Move callers over, then delete the old class.** Until it is gone, you have two rules to maintain.

**Stop there.** Three formulas do not need three classes, a base class and a factory.

### 9.4 A worked example: splitting a large class

**The smell.** Four fields always travel together, and several methods use only those four. That group is a class without a name.

```ruby
class LegacyCustomer
  attr_reader :name, :street, :city, :postcode, :country

  def initialize(name:, street:, city:, postcode:, country:)
    @name = name
    @street = street
    @city = city
    @postcode = postcode
    @country = country
  end

  def label = [name, street, "#{city} #{postcode}", country].join("\n")
  def domestic? = country == "IN"

  def same_address?(other)
    [street, city, postcode, country] == [other.street, other.city, other.postcode, other.country]
  end
end
```

**Step 1. Test the group:** remove one field. If the others stop making sense, they belong together. A street without a city does not.

**Step 2. Create `Address`** and move its methods over one at a time, smallest first. Keep the old methods and let them call the new ones.

**Step 3. Change the callers,** then delete what is no longer used.

```ruby
Address = Data.define(:street, :city, :postcode, :country) do
  def lines = [street, "#{city} #{postcode}", country]
  def domestic? = country == "IN"
end

class Customer
  attr_reader :name, :address

  delegate :domestic?, to: :address

  def initialize(name:, address:)
    @name = name
    @address = address
  end

  def label = [name, *address.lines].join("\n")
  def same_address?(other) = address == other.address
end
```

**What you gained.** `Data` compares by value, so `same_address?` is now one short line and cannot miss a field. An invoice or a warehouse can use `Address` too.

**In Active Record** you do not need new columns. Build the value from the ones you have:

```ruby
def address = Address.new(street:, city:, postcode:, country:)
```

**Which part to take out first?** The one with the fewest links to the rest. If the new class needs most of the old one, choose a different part.

### 9.5 A worked example: repeated `nil` checks

**The smell.** Every method asks whether there is a plan, and each one repeats what "no plan" means.

```ruby
class LegacyAccount
  attr_reader :plan

  def initialize(plan: nil)
    @plan = plan
  end

  def heading = "#{plan&.name || 'Free'} plan"
  def can_invite?(members) = members < (plan ? plan.seats : 1)
  def paid? = plan ? plan.price_cents.positive? : false
end
```

**Step 1. Ask what `nil` means here.** This decides everything:

| `nil` means | Do this |
|---|---|
| Something is wrong | Raise where it enters. Do not hide it |
| Not known yet | Keep `nil`, and show it as unknown |
| A normal case with its own behavior | Give it an object, as below |

**Step 2. Create an object for the normal case** and choose it in one place.

```ruby
Plan = Data.define(:name, :seats, :price_cents) do
  def paid? = price_cents.positive?
end

# "No plan" is a plan: it has a name, a limit and a price.
FREE_PLAN = Plan.new(name: "Free", seats: 1, price_cents: 0)

class Account
  attr_reader :plan

  delegate :paid?, to: :plan

  def initialize(plan: nil)
    @plan = plan || FREE_PLAN
  end

  def heading = "#{plan.name} plan"
  def can_invite?(members) = members < plan.seats
end
```

**Step 3. Search for the checks that are left,** such as `if account.plan`. They are now always true, so each one is a bug until you change it.

**What you gained.** The rule "one seat for free" is written once. `Plan` and `FREE_PLAN` are the same class, so they cannot drift apart. You only need a separate null class when the behavior differs, not just the values.

### 9.6 A worked example: inheritance to composition

**The smell.** The class inherits to save a few lines, and gets about 200 methods it never wanted.

```ruby
class LegacyPlaylist < Array
  LIMIT = 3

  def add(song)
    raise ArgumentError, "the playlist is full" if size >= LIMIT

    self << song
  end
end
```

The limit does not hold. `push`, `concat` and `insert` all skip it, and `playlist + other` returns a plain array.

**Step 1. List the methods callers really use.** Search the code. Here they are `add`, `each`, `size` and `empty?`.

**Step 2. Hold the list instead of being one,** and pass on only those methods.

```ruby
class Playlist
  include Enumerable

  LIMIT = 3

  delegate :each, :size, :empty?, to: :@songs

  def initialize
    @songs = []
  end

  def add(song)
    raise ArgumentError, "the playlist is full" if size >= LIMIT

    @songs << song
    self
  end
end
```

**Step 3. Run the specs.** Any `NoMethodError` is a caller you missed. Decide whether it should have had that access.

**What you gained.** `add` is the only way in, so the limit holds. `Enumerable` still gives you `map`, `select` and the rest.

**The same change in Rails:** a model that inherits from another only to share code should use a collaborator, or a concern if it is really the same ability (Handbook 6.8 and 13.6).

**Keep inheritance when** the subclass can do everything its parent promises, and the parent is made for it, such as `ApplicationRecord`.

---

## 10. Patterns that look alike

| These two | Ask |
|---|---|
| **Strategy** or **State** | Who chooses? The caller picks a strategy. An object moves itself from state to state |
| **Strategy** or **Template Method** | Passed in, or inherited? Prefer passed in |
| **Strategy** or **Command** | A way of doing something, or a specific thing to do? |
| **Adapter** or **Facade** | Changing one interface to fit, or making several parts simple? |
| **Adapter** or **Bridge** | Fixing a mismatch that exists, or separating two things on purpose? |
| **Decorator** or **Proxy** | Adding behavior, or controlling access? Both keep the same methods |
| **Decorator** or **Adapter** | Same interface with more behavior, or a different interface? |
| **Decorator** or **Chain** | Every layer usually runs, or one step may end it? |
| **Factory** or **Builder** | Choosing a class, or assembling the pieces of one object? |
| **Factory** or **Abstract Factory** | One object, or several that must match? |
| **Mediator** or **Observer** | A coordinator that knows everyone, or a sender that knows nobody? |
| **Facade** or **Mediator** | Do the parts know about it? They do not know a facade. They do know a mediator |
| **Memento** or **Command** | Restoring saved state, or reversing one action? |
| **Chain** or **Pipeline** | Does the first match end it, or does every step run? |
| **Factory** or **Registry** | Are all the options in your app, or added from outside? |
| **Circuit breaker** or **Retry** | Is the service down, or did one call fail? A retry adds calls; a breaker removes them |
| **STI** or **`delegated_type`** | Same columns, or different ones? |

## 11. Patterns working together

Real code mixes patterns without announcing them. This checkout mixes several:

```ruby
# Strategy: how much to take off. Composite and Null Object work without extra code here.
module Discounts
  NONE = ->(_cents) { 0 }
  PERCENT_10 = ->(cents) { cents / 10 }
  FLAT_500 = ->(cents) { [500, cents].min }

  BY_CODE = { "TEN" => PERCENT_10, "FIVER" => FLAT_500 }.freeze

  def self.for(code)
    return NONE if code.blank?

    BY_CODE.fetch(code.upcase) { raise ArgumentError, "unknown code: #{code}" }
  end
end

class Checkout
  # gateway is an adapter. In production it is wrapped in LimitedGateway, a decorator.
  def initialize(gateway:)
    @gateway = gateway
  end

  def call(items, code: nil)
    subtotal = items.sum(&:price_cents)
    total = subtotal - Discounts.for(code).call(subtotal)

    ActiveSupport::Notifications.instrument("paid.checkout", total:) { @gateway.charge(total) }
  end
end
```

| Part | Pattern |
|---|---|
| `Discounts::BY_CODE` | Strategy, chosen by a small factory method |
| `Discounts::NONE` | Null object: no code means "take off nothing", with no `if` in `Checkout` |
| `items`, which may include a `Bundle` | Composite (6.3) |
| `gateway` | Adapter, optionally wrapped in decorators (6.1, 6.4) |
| `instrument` | Observer, for metrics only |

`Checkout` itself is about ten lines and names no pattern. That is the goal: **the reader sees a checkout, not a pattern catalog.**

## 12. Removing a pattern

Patterns outlive their reasons. Remove one when:

- a factory creates only one class
- a base class has one subclass
- a strategy has one option, and has had only one for a year
- a facade or presenter only passes calls on
- an event has one listener in the same app
- a new developer needs a diagram to follow one request

**How:** cover the behavior with a spec, inline the simplest layer, run the specs, and repeat.

**Signs of pattern fever:** class names that contain `Factory`, `Strategy`, `Manager`, `Handler` or `AbstractBase`; more files than behaviors; and "in case we need it later" in a pull request.

## 13. Testing

| Pattern | Test |
|---|---|
| Factory, Strategy | Each name gives the right result, and an unknown name raises |
| Adapter | Request built, response read, vendor errors translated. Run shared examples against the fake and the real one (Handbook 41.2) |
| Decorator, Proxy | The extra behavior, and that the normal result is unchanged |
| Composite | One item, a group, and a group inside a group |
| Chain | Each rule, the order, and what happens when nothing matches |
| Command | `call`, `undo`, and undo with nothing to undo |
| Iterator | Empty, one page, several pages, and that it stops early |
| Memento | Changing the object does not change the snapshot |
| Observer | The event and its data are sent. Remove the subscriber afterwards |
| State | Every allowed move, and at least one refused move |
| Template Method | Each subclass through the public method, not its private steps |
| Prototype | Changing the copy does not change the original |
| Pipeline | Each step alone, then all of them together once |
| Circuit breaker | It opens after the limit, does not call while open, and recovers. Pass in a clock, so the spec never sleeps |
| Registry | A repeated name raises, and nothing can be added after boot |

**Test behavior, not structure.** A spec that says "uses the strategy class" breaks when you simplify, and it protects nothing.

**Specs for the everyday patterns.** They are short, and each one covers a failure as well as the normal case:

```ruby
require "rails_helper"

RSpec.describe Channels do
  it "builds the channel by name and refuses unknown names" do
    expect(described_class.build("sms")).to be_a(Channels::Sms)
    expect { described_class.build("fax") }.to raise_error(KeyError)
  end
end

RSpec.describe SmsGateway do
  # A small stand-in for the vendor's client, with the vendor's method name.
  let(:client) { Struct.new(:reply) { def send_message(_payload) = reply.call } }

  it "returns our id" do
    gateway = described_class.new(client: client.new(-> { { "msg_uuid" => "m-1" } }))

    expect(gateway.deliver(to: "+911234567890", body: "Hi")).to eq("m-1")
  end

  it "turns a vendor timeout into our error" do
    gateway = described_class.new(client: client.new(-> { raise Timeout::Error }))

    expect { gateway.deliver(to: "+911234567890", body: "Hi") }.to raise_error(SmsGateway::Unavailable)
  end
end

RSpec.describe Shipping do
  it "charges by weight, and not at all for pickup" do
    expect(described_class.cost_cents("standard", grams: 2_500)).to eq(700)
    expect(described_class.cost_cents("pickup", grams: 2_500)).to eq(0)
  end

  it "refuses a method it does not know" do
    expect { described_class.cost_cents("exprss", grams: 1) }.to raise_error(KeyError)
  end
end

RSpec.describe DeliveryQuote do
  let(:geocoder) { Struct.new(:places) { def locate(address) = places.fetch(address) } }
  let(:router) { Struct.new(:km) { def distance_km(_from, _to) = km } }
  let(:tariff) { Struct.new(:per_km) { def price_cents(km) = km * per_km } }
  let(:quote) do
    described_class.new(geocoder: geocoder.new({ "Pune" => 1, "Goa" => 2 }), router: router.new(450), tariff: tariff.new(3))
  end

  it "prices the distance between two places" do
    expect(quote.price_cents(from: "Pune", to: "Goa")).to eq(1_350)
  end

  it "does not hide an address it cannot find" do
    expect { quote.price_cents(from: "Pune", to: "Nowhere") }.to raise_error(KeyError)
  end
end

RSpec.describe Post do
  let(:post) { described_class.create!(body: "Hello") }

  it "goes through review, then only collects corrections" do
    post.submit
    expect { post.edit("Sneaky change") }.to raise_error(Post::NotAllowed, /edit a post that is in_review/)

    post.publish
    post.edit("It was Tuesday")

    expect(post.reload.body).to eq("Hello\n\nCorrection: It was Tuesday")
  end

  it "uses the saved status, not an old copy" do
    old_copy = described_class.find(post.id)
    post.submit

    expect { old_copy.edit("Late edit") }.to raise_error(Post::NotAllowed)
  end
end
```

## 14. Reviewing, and working with AI agents

### 14.1 Review checklist

- [ ] The pull request names the problem the pattern solves today.
- [ ] There are at least two real cases.
- [ ] A method, hash or block would not be enough.
- [ ] Rails does not already provide it.
- [ ] Classes are named after their job.
- [ ] Unknown cases raise.
- [ ] Shared objects are frozen.
- [ ] A fallback tells people that data is missing or old.
- [ ] The code it replaced is gone.

### 14.2 Block for AGENTS.md or CLAUDE.md

AI agents add patterns too early, often in a Java style. Paste this in:

```markdown
## Design patterns

- Do not introduce a pattern unless two real cases exist now. Say which.
- Try in this order: method, hash with fetch, block or lambda, class.
- Use what Ruby and Rails provide: Enumerable, Data, SimpleDelegator, Active Job,
  ActiveSupport::Notifications, scopes, enum.
- No abstract base class for one implementation. No interfaces.
- No Singleton with changeable state. Pass dependencies in as keyword arguments.
- Wrap every outside service in one adapter with our names and our errors.
- Name classes after their job, never after a pattern.
- Unknown keys, types and states must raise.
- When refactoring to a pattern, first write specs for current behavior, then
  delete the old code in the same piece of work.
```

---

## A. Glossary

| Term | Meaning |
|---|---|
| **Collaborator** | Another object that a class uses to do its job |
| **Composition** | Building an object from other objects, instead of inheriting |
| **Delegation** | Passing a call on to another object |
| **Dependency injection** | Handing an object what it needs, usually as a keyword argument |
| **Duck typing** | Caring whether an object responds to a method, not what class it is |
| **Fallback** | What the app does when its first choice is not available |
| **Hook** | A method a parent class calls so that subclasses can fill it in |
| **Interface** | The methods an object answers to. In Ruby it is an agreement, not a keyword |
| **Polymorphism** | Different objects answering the same method in their own way |
| **Refactoring** | Changing structure without changing behavior |
| **Recursive query** | A query that uses its own result to find the next level, such as children of children |
| **Smell** | A sign that code may have a deeper problem |
| **Wrapper** | An object that holds another and stands in front of it |

## B. Upkeep and credits

- Review this at each Rails minor release. Change a rating when experience disagrees with it.
- Add a pattern only if it solved a real problem in your code at least twice.

| Version | Date | Change |
|---|---|---|
| 1.0 | 2026-12-30 | First edition |
| 1.1 | 2026-12-30 | Added delegated types, circuit breaker, registry and pipeline; database versions of State, Composite and Memento; three worked refactorings; "Avoid" examples for most patterns; specs for the everyday ones. Corrected 7.1, which approved medium refunds without a manager |

**Credits.** The choice of patterns, their purposes and the list of smells follow these books by Alexander Shvets. The explanations are paraphrased. The ratings, Rails advice and code are original to this handbook.

- *Dive Into Design Patterns* (2019)
- *Dive Into Refactoring* (2019)

The classic catalog comes from Gamma, Helm, Johnson and Vlissides, *Design Patterns* (1994).
