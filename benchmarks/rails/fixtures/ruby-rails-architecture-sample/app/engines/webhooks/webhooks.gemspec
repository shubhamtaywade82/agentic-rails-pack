require_relative "lib/webhooks/version"

Gem::Specification.new do |spec|
  spec.name    = "webhooks"
  spec.version = Webhooks::VERSION
  spec.authors = [ "Your team" ]
  spec.summary = "Receives signed webhooks and hands each one to the host application once."
  spec.files   = Dir["{app,config,db,lib}/**/*"]

  spec.add_dependency "rails", ">= 8.1"
end
