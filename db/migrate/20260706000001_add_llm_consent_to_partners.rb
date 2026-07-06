# frozen_string_literal: true

# Adds explicit, revocable consent for sending minimized game context to an LLM provider.
class AddLlmConsentToPartners < ActiveRecord::Migration[7.2]
  def change
    add_column :partners, :llm_consent_at, :datetime
  end
end
