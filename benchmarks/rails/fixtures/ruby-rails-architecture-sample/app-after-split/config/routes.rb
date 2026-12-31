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
