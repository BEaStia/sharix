# frozen_string_literal: true

source "https://rubygems.org"

ruby "3.4.8"

# Rails
gem "rails", "~> 7.2.2"
gem "pg", "~> 1.5"
gem "puma", "~> 6.4"

# JSON
gem "oj", "~> 3.16"
gem "rack-cors", "~> 2.0"

# Authentication
gem "devise", "~> 4.9"
gem "devise-jwt", "~> 0.11"

# Admin Panel
gem "activeadmin", "~> 3.2"
gem "sassc-rails" # Required for ActiveAdmin

# API Documentation
gem "rswag-api", "~> 2.11"
gem "rswag-ui", "~> 2.11"

# Background Jobs
gem "sidekiq", "~> 7.2"

# Utilities
gem "bootsnap", require: false
gem "aasm", "~> 5.5"        # State machine
gem "kaminari", "~> 1.2"    # Pagination
gem "ransack", "~> 4.1"     # Search

# Telegram Bot
gem "telegram-bot-ruby", "~> 1.0"
gem "inertia_rails"

# Windows timezone data
gem "tzinfo-data", platforms: %i[windows jruby]

group :development, :test do
  gem "dotenv-rails", "~> 3.1"
  gem "rspec-rails", "~> 6.1"
  gem "rswag-specs", "~> 2.11"
  gem "factory_bot_rails", "~> 6.4"
  gem "faker", "~> 3.2"
  gem "pry-rails", "~> 0.3"

  # Rubocop
  gem "rubocop", "~> 1.59", require: false
  gem "rubocop-rails", "~> 2.23", require: false
  gem "rubocop-rspec", "~> 3.10", require: false

  gem "debug", platforms: %i[mri windows], require: "debug/prelude"
  gem "brakeman", require: false
end

group :test do
  gem "shoulda-matchers", "~> 5.3"
  gem "database_cleaner-active_record", "~> 2.1"
  gem "simplecov", "~> 0.22", require: false
end

gem "vite_rails", "~> 3.11"
