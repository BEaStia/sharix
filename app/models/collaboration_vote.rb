# frozen_string_literal: true

# Голос за коллаборацию в игре
class CollaborationVote < ApplicationRecord
  belongs_to :game_session
  belongs_to :voter, class_name: 'Partner'
  belongs_to :collaboration

  # Validations
  validates :round, presence: true, numericality: { greater_than: 0 }
  validates :voter_id, uniqueness: { scope: %i[game_session_id round], message: 'уже голосовал в этом раунде' }
  validate :cannot_vote_for_own_collaboration

  # Scopes
  scope :for_round, ->(round) { where(round: round) }

  # Callbacks
  after_create :award_chip_to_collaboration_author

  private

  def cannot_vote_for_own_collaboration
    return unless collaboration&.initiator_id == voter_id

    errors.add(:collaboration, 'нельзя голосовать за свою коллаборацию')
  end

  def award_chip_to_collaboration_author
    collaboration.initiator.add_chips!(1)

    # Также добавляем участнику игры
    participant = game_session.game_participants.find_by(partner: collaboration.initiator)
    participant&.add_chips!(1)
  end
end
