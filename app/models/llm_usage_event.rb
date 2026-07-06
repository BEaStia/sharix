# frozen_string_literal: true

# Metadata-only reservation for enforcing the per-partner LLM request budget.
class LlmUsageEvent < ApplicationRecord
  STATUSES = %w[started success invalid_output provider_error].freeze

  belongs_to :partner

  validates :status, inclusion: { in: STATUSES }
  validates :token_budget, numericality: { greater_than: 0 }
end
