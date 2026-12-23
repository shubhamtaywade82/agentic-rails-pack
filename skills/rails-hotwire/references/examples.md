# Reference example

Reference for the `rails-hotwire` skill. Load it on demand. The operating rules, invariants, and verification steps stay in the skill's `SKILL.md`.

## Reference example

A Turbo Stream broadcast after a state change, with the frame that consumes it and a Stimulus controller limited to presentation.

```ruby
class InvoicesController < ApplicationController
  def create
    @invoice = current_account.invoices.create!(invoice_params)

    respond_to do |format|
      # Controller responds with a Turbo Stream; broadcasts to subscribed streams
      # belong to the model (or a job), not the controller:
      #   class Invoice < ApplicationRecord
      #     after_create_commit { broadcast_append_to(account, :invoices, target: "invoices") }
      #   end
      format.turbo_stream do
        render turbo_stream: turbo_stream.append("invoices", partial: "invoices/invoice",
                                                       locals: { invoice: @invoice })
      end
      format.html { redirect_to invoices_path }
    end
  end
end

# app/views/invoices/_invoice.html.erb:
#   <%= turbo_frame_tag dom_id(invoice) do %>
#     <%= render "invoices/line", invoice: invoice %>
#   <% end %>
#
# app/javascript/controllers/reveal_controller.js keeps DOM-only concerns (show/hide)
# and never owns domain state - state changes flow through Turbo Stream updates.
```
