Webhooks::Engine.routes.draw do
  post ":provider", to: "events#create"
end
