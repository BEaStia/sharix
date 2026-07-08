# frozen_string_literal: true

# Adds per-partner final agreement confirmations for game collaborations.
class AddAgreementConfirmationsToCollaborations < ActiveRecord::Migration[7.2]
  def change
    add_column :collaborations, :agreement_confirmations, :jsonb, default: {}, null: false
  end
end
