#!/usr/bin/env ruby
# frozen_string_literal: true

require_relative '../config/environment'

report = Llm::IdeationEvaluator.call(Rails.root.join('config/llm_ideation_eval.yml'))
puts JSON.pretty_generate(report)
exit(report[:passed] ? 0 : 1)
