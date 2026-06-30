# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Collaboration do
  describe 'validations' do
    it { is_expected.to validate_presence_of(:title) }
    it { is_expected.to validate_length_of(:hypotheses).is_at_most(10) }
  end

  describe 'associations' do
    it { is_expected.to belong_to(:initiator).class_name('Partner') }
    it { is_expected.to belong_to(:target).class_name('Partner').optional }
    it { is_expected.to belong_to(:card).optional }
    it { is_expected.to belong_to(:quest).optional }
    it { is_expected.to belong_to(:game_session).optional }
    it { is_expected.to have_many(:votes).dependent(:destroy) }
  end

  describe 'enums' do
    it do
      is_expected.to define_enum_for(:status)
        .with_values(draft: 0, proposed: 1, negotiating: 2, agreed: 3, completed: 4, rejected: 5)
        .with_prefix
    end
  end

  describe 'state machine' do
    let(:collaboration) { create(:collaboration) }

    describe '#propose' do
      it 'transitions from draft to proposed' do
        expect(collaboration).to be_status_draft
        collaboration.propose!
        expect(collaboration).to be_status_proposed
      end
    end

    describe '#agree' do
      let(:collaboration) { create(:collaboration, :proposed) }

      it 'transitions to agreed and sets agreed_at' do
        collaboration.agree!
        expect(collaboration).to be_status_agreed
        expect(collaboration.agreed_at).to be_present
      end

      it 'increments partner collaboration counts' do
        expect { collaboration.agree! }
          .to change { collaboration.initiator.reload.total_collaborations_count }.by(1)
      end
    end

    describe '#complete' do
      let(:collaboration) { create(:collaboration, :agreed) }

      it 'transitions to completed and sets completed_at' do
        collaboration.complete!
        expect(collaboration).to be_status_completed
        expect(collaboration.completed_at).to be_present
      end

      it 'increments completed collaboration counts' do
        expect { collaboration.complete! }
          .to change { collaboration.initiator.reload.completed_collaborations_count }.by(1)
      end
    end

    describe '#reject' do
      let(:collaboration) { create(:collaboration, :proposed) }

      it 'transitions to rejected' do
        collaboration.reject!
        expect(collaboration).to be_status_rejected
      end
    end
  end

  describe '#participants' do
    let(:initiator) { create(:partner) }
    let(:target) { create(:partner) }
    let(:collaboration) { create(:collaboration, initiator: initiator, target: target) }

    it 'returns both initiator and target' do
      expect(collaboration.participants).to contain_exactly(initiator, target)
    end

    context 'without target' do
      let(:collaboration) { create(:collaboration, initiator: initiator, target: nil) }

      it 'returns only initiator' do
        expect(collaboration.participants).to contain_exactly(initiator)
      end
    end
  end

  describe '#add_hypothesis' do
    let(:collaboration) { create(:collaboration, hypotheses: []) }

    it 'adds a hypothesis' do
      collaboration.add_hypothesis(title: 'Test', description: 'Description')
      expect(collaboration.hypotheses.length).to eq(1)
      expect(collaboration.hypotheses.first['title']).to eq('Test')
    end
  end

  describe '#votes_count' do
    let(:game_session) { create(:game_session, :active) }
    let(:collaboration) { create(:collaboration, :in_game, game_session: game_session) }

    it 'returns the number of votes' do
      create_list(:collaboration_vote, 3, collaboration: collaboration, game_session: game_session)
      expect(collaboration.votes_count).to eq(3)
    end
  end
end
