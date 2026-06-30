# frozen_string_literal: true

require 'oj'

Oj.optimize_rails
Oj.default_options = {
  mode: :compat,
  time_format: :ruby,
  use_as_json: true
}
