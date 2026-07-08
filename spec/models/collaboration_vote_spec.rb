# frozen_string_literal: true

require 'rails_helper'

RSpec.describe CollaborationVote do
  describe 'validations' do
    it 'allows one vote per participant per round' do
      game_session = create(:game_session, :voting)
      voter = create(:partner, :complete)
      target = create(:partner, :complete)
      collaboration = create(:collaboration, :proposed, :in_game, game_session: game_session, initiator: target, round: 1)
      create(:collaboration_vote, game_session: game_session, voter: voter, collaboration: collaboration, round: 1)

      duplicate = build(:collaboration_vote, game_session: game_session, voter: voter, collaboration: collaboration, round: 1)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:voter_id]).to include('уже голосовал в этом раунде')
    end

    it 'rejects voting for an own collaboration' do
      game_session = create(:game_session, :voting)
      voter = create(:partner, :complete)
      collaboration = create(:collaboration, :proposed, :in_game, game_session: game_session, initiator: voter, round: 1)

      vote = build(:collaboration_vote, game_session: game_session, voter: voter, collaboration: collaboration, round: 1)

      expect(vote).not_to be_valid
      expect(vote.errors[:collaboration]).to include('нельзя голосовать за свою коллаборацию')
    end
  end
end
