# Rails Routing Examples and Review Checklist

Load when reviewing complete `config/routes.rb` DSL examples or full routing pre-merge checklists.

## Reference example

Routes naming explicit REST resources, reusable concerns, mounted constraints, and `direct` helpers:

```ruby
Rails.application.routes.draw do
  root "dashboard#show"

  concern :paginated do
    get "page/:page", action: :index, on: :collection
  end

  scope "/billing", as: :billing do
    resources :invoices, concerns: :paginated, param: :reference do
      member do
        put :void          # explicit state transition, not POST /invoices/:id/void-it
      end
      collection do
        get :overdue
      end
    end
  end

  constraints(IpAllowlist.new) do
    mount Sidekiq::Web => "/sidekiq" # administrative surface behind a constraint
  end

  direct :help_center do
    "https://help.example.com"       # named URL helper for an external target
  end
end
```

## Detailed review checklist

- Ruby/Rails version resolved and effective `bin/rails routes` inspected.
- Literal routes declared before overlapping dynamic/catch-all routes; first matching route wins.
- Nested routes justified and kept shallow (`shallow: true`) where member IDs stand cleanly alone.
- `namespace` vs `scope(module:, path:, as:)` dimensions verified against helper callers.
- Constraints cheap, deterministic, side-effect free, and separate from server-side authorization.
- Redirects avoid open host redirects; mounted engines/Rack apps verify CSRF, proxy prefix, and auth.
- `assert_generates`, `assert_recognizes`, `assert_routing`, and integration negative paths pass.
