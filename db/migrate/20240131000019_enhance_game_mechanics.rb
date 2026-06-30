# frozen_string_literal: true

class EnhanceGameMechanics < ActiveRecord::Migration[7.1]
  def change
    # Track drawn cards to avoid duplicates within a game session
    add_column :game_participants, :drawn_card_ids, :jsonb, default: []

    # Add extra_turns counter for special cells
    add_column :game_participants, :extra_turns, :integer, default: 0, null: false

    # Add final round flag and agreement tracking to game sessions
    add_column :game_sessions, :is_final_round, :boolean, default: false
    add_column :game_sessions, :final_round_started_at, :datetime

    # Add agreement fields to collaborations for final round
    add_column :collaborations, :agreement_signed, :boolean, default: false
    add_column :collaborations, :agreement_signed_at, :datetime

    # Add card description for better display
    add_column :cards, :partner_example, :string # Example: "Яндекс.Еда, Delivery Club"
    add_column :cards, :collaboration_hint, :text # Hint for collaboration ideas
  end
end
