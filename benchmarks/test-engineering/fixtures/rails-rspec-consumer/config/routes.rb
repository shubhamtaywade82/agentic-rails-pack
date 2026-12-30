Rails.application.routes.draw do
  resources :orders, only: [:index, :create]
  resources :invitations, only: [:create]
  resources :results, only: [:index, :create]
  resources :signups, only: [:new, :create]
  root "localized_pages#index"

  get "up" => "rails/health#show", as: :rails_health_check
end
