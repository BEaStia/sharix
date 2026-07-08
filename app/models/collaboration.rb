# frozen_string_literal: true

# Коллаборация между партнерами
class Collaboration < ApplicationRecord
  include AASM

  enum :status, {
    draft: 0,
    proposed: 1,
    negotiating: 2,
    agreed: 3,
    completed: 4,
    rejected: 5
  }, prefix: true

  belongs_to :initiator, class_name: 'Partner'
  belongs_to :target, class_name: 'Partner', optional: true
  belongs_to :card, optional: true
  belongs_to :quest, optional: true
  belongs_to :game_session, optional: true

  has_many :votes, class_name: 'CollaborationVote', dependent: :destroy

  # Validations
  validates :title, presence: true
  validates :hypotheses, length: { maximum: 10 }

  # AASM State Machine
  aasm column: :status, enum: true do
    state :draft, initial: true
    state :proposed
    state :negotiating
    state :agreed
    state :completed
    state :rejected

    event :propose do
      transitions from: :draft, to: :proposed
    end

    event :start_negotiation do
      transitions from: :proposed, to: :negotiating
    end

    event :agree do
      transitions from: %i[proposed negotiating], to: :agreed
      after do
        update!(agreed_at: Time.current)
        increment_partner_stats
      end
    end

    event :complete do
      transitions from: :agreed, to: :completed
      after do
        update!(completed_at: Time.current)
        increment_completion_stats
      end
    end

    event :reject do
      transitions from: %i[draft proposed negotiating], to: :rejected
    end
  end

  # Scopes
  scope :active, -> { where(status: %i[proposed negotiating agreed]) }
  scope :for_partner, ->(partner) { where('initiator_id = ? OR target_id = ?', partner.id, partner.id) }
  scope :in_game, ->(session) { where(game_session: session) }

  def participants
    [initiator, target].compact
  end

  def agreement_required_partner_ids
    participants.map(&:id)
  end

  def agreement_confirmed_by?(partner)
    agreement_confirmations.key?(partner.id)
  end

  def agreement_fully_confirmed?
    required_ids = agreement_required_partner_ids
    required_ids.size >= 2 && required_ids.all? { |partner_id| agreement_confirmations.key?(partner_id) }
  end

  def record_agreement_confirmation!(partner, text:)
    raise ArgumentError, 'Partner is not part of this collaboration' unless participants.include?(partner)

    confirmations = agreement_confirmations.merge(
      partner.id => {
        'partner_id' => partner.id,
        'confirmed_at' => Time.current.iso8601
      }
    )

    update!(
      agreement_text: text.presence || agreement_text,
      agreement_confirmations: confirmations
    )
  end

  def votes_count
    votes.count
  end

  def add_hypothesis(title:, description:)
    self.hypotheses ||= []
    hypotheses << { title: title, description: description }
    save
  end

  def calculate_roi!
    return unless initiator && target

    result = RoiCalculatorService.call(initiator, target, self)
    update!(
      estimated_roi: result[:roi],
      roi_calculation: result[:details]
    )
    result
  end

  private

  def increment_partner_stats
    initiator.increment!(:total_collaborations_count)
    target&.increment!(:total_collaborations_count)
  end

  def increment_completion_stats
    initiator.increment!(:completed_collaborations_count)
    target&.increment!(:completed_collaborations_count)
  end
end
