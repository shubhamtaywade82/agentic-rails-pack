# spec/rails_helper.rb or a focused system-test support file
require "fileutils"

Capybara.save_path = Rails.root.join("tmp", "screenshots").to_s
FileUtils.mkdir_p(Capybara.save_path)
