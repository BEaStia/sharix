# frozen_string_literal: true

class CreateCollaborationVotes < ActiveRecord::Migration[7.1]
  def change
    create_table :collaboration_votes, id: :uuid do |t|
      t.references :game_session, null: false, foreign_key: true, type: :uuid
      t.references :voter, null: false, foreign_key: { to_table: :partners }, type: :uuid
      t.references :collaboration, null: false, foreign_key: true, type: :uuid

      t.integer :round, null: false

      t.timestamps
    end

    add_index :collaboration_votes, %i[game_session_id round voter_id], unique: true,
                                                                        name: 'idx_votes_unique_per_round'
  end
end
