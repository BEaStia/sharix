# frozen_string_literal: true

# Игровая сессия
class GameSession < ApplicationRecord
  include AASM

  enum :status, { waiting: 0, active: 1, voting: 2, finished: 3 }, prefix: true

  belongs_to :moderator, class_name: 'Partner', optional: true
  has_many :game_participants, dependent: :destroy
  has_many :partners, through: :game_participants
  has_many :collaborations, dependent: :nullify
  has_many :votes, class_name: 'CollaborationVote', dependent: :destroy

  # Validations
  validates :join_code, presence: true, uniqueness: true
  validates :max_participants, numericality: { greater_than: 1, less_than_or_equal_to: 20 }
  validates :max_rounds, numericality: { greater_than: 0 }

  # Callbacks
  before_validation :generate_join_code, on: :create

  # AASM State Machine
  aasm column: :status, enum: true do
    state :waiting, initial: true
    state :active
    state :voting
    state :finished

    event :start_game do
      transitions from: :waiting, to: :active, guard: :enough_participants?
      after do
        update!(started_at: Time.current, current_round: 1, current_turn_started_at: Time.current)
        assign_turn_orders
      end
    end

    event :start_voting do
      transitions from: :active, to: :voting
      after do
        update!(current_turn_started_at: nil)
      end
    end

    event :next_round do
      transitions from: :voting, to: :active, guard: :can_continue?
      after do
        increment!(:current_round)
        activate_first_participant!
      end
    end

    event :finish_game do
      transitions from: %i[active voting], to: :finished
      after { update!(finished_at: Time.current, current_turn_started_at: nil) }
    end
  end

  # Scopes
  scope :joinable, -> { status_waiting.where('max_participants > (SELECT COUNT(*) FROM game_participants WHERE game_session_id = game_sessions.id)') }

  def add_participant(partner)
    return false if game_participants.count >= max_participants
    return false unless status_waiting?
    return false if partners.exists?(id: partner.id)
    return false if blocked_partner_ids.include?(partner.id)

    game_participants.create!(partner: partner, turn_order: game_participants.count + 1)
  end

  def kick_participant!(partner)
    participant = game_participants.find_by(partner: partner)
    return false unless participant

    was_current_turn = participant.is_current_turn?
    participant.destroy!
    normalize_turn_state! if was_current_turn
    reassign_turn_orders!

    participant
  end

  def ban_partner!(partner)
    transaction do
      self.blocked_partner_ids = (blocked_partner_ids + [partner.id]).uniq
      save!
      kick_participant!(partner)
    end

    true
  end

  def force_advance!
    if status_active?
      advance_turn
      { status: :turn_advanced, current_participant: current_participant&.partner }
    elsif status_voting?
      next_round!
      { status: :round_advanced, current_participant: current_participant&.partner }
    else
      raise ArgumentError, 'Нельзя форсировать переход в этом состоянии'
    end
  end

  def current_participant
    game_participants.find_by(is_current_turn: true)
  end

  def advance_turn
    current = current_participant
    return unless current

    current.update!(is_current_turn: false)

    next_order = (current.turn_order % game_participants.count) + 1
    next_participant = game_participants.find_by(turn_order: next_order)

    # Если прошли полный круг - голосование
    if next_order == 1
      start_voting!
    else
      next_participant.update!(is_current_turn: true)
      update!(current_turn_started_at: Time.current)
    end
  end

  def round_collaborations
    collaborations.where(round: current_round)
  end

  def round_winner
    round_collaborations
      .joins(:votes)
      .where(collaboration_votes: { round: current_round })
      .group('collaborations.id')
      .order('COUNT(collaboration_votes.id) DESC')
      .first
  end

  # Все подписанные договоренности финального раунда
  def signed_agreements
    collaborations.where(agreement_signed: true)
  end

  # Проверка: идёт ли финальный раунд
  def is_final_round?
    is_final_round && status_finished?
  end

  private

  def generate_join_code
    self.join_code ||= SecureRandom.alphanumeric(6).upcase
  end

  def enough_participants?
    game_participants.count >= 2
  end

  def can_continue?
    current_round < max_rounds
  end

  def assign_turn_orders
    game_participants.shuffle.each_with_index do |participant, index|
      participant.update!(turn_order: index + 1, is_current_turn: index.zero?)
    end
  end

  def activate_first_participant!
    game_participants.update_all(is_current_turn: false)

    first_participant = game_participants.find_by(turn_order: 1)
    first_participant&.update!(is_current_turn: true)
    update!(current_turn_started_at: Time.current)
  end

  def reassign_turn_orders!
    game_participants.order(:turn_order).each_with_index do |participant, index|
      participant.update_columns(turn_order: index + 1)
    end
  end

  def normalize_turn_state!
    game_participants.update_all(is_current_turn: false)

    return if game_participants.blank?

    next_participant = game_participants.order(:turn_order).first
    next_participant.update!(is_current_turn: true)
    update!(current_turn_started_at: Time.current) if status_active?
  end
end
