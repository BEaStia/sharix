# frozen_string_literal: true

# Участник игровой сессии
class GameParticipant < ApplicationRecord
  LEVEL_THRESHOLDS = {
    local: 1..10,
    city: 11..20,
    federal: 21..30,
    global: 31..40
  }.freeze

  enum :current_level, { local: 0, city: 1, federal: 2, global: 3 }, prefix: true

  belongs_to :game_session
  belongs_to :partner

  # Validations
  validates :position, numericality: { in: 1..40 }
  validates :turn_order, numericality: { greater_than: 0 }
  validates :partner_id, uniqueness: { scope: :game_session_id }

  # Scopes
  scope :by_turn_order, -> { order(:turn_order) }
  scope :by_chips, -> { order(chips: :desc) }

  def roll_dice!
    dice = rand(1..6)
    new_position = [position + dice, 40].min

    old_level = current_level
    new_level = self.class.position_to_level(new_position)

    transaction do
      update!(position: new_position, current_level: new_level)

      # Бонус за переход на новый уровень (от модератора)
      if self.class.current_levels[new_level] > self.class.current_levels[old_level]
        add_chips!(1)
        partner.add_chips!(1)
      end
    end

    { dice: dice, new_position: new_position, level_up: new_level != old_level }
  end

  def add_chips!(amount)
    increment!(:chips, amount)
  end

  # Вытянуть карточку, избегая дубликатов
  def draw_card
    excluded = drawn_card_ids || []
    card = Card.draw_for_position(position, excluded_ids: excluded)

    if card&.persisted?
      update!(drawn_card_ids: excluded + [card.id])
    end

    card
  end

  # Есть ли дополнительный ход
  def has_extra_turn?
    extra_turns.positive?
  end

  # Использовать дополнительный ход
  def use_extra_turn!
    decrement!(:extra_turns) if extra_turns.positive?
  end

  # Добавить дополнительный ход
  def grant_extra_turn!
    increment!(:extra_turns)
  end

  def self.position_to_level(position)
    LEVEL_THRESHOLDS.find { |_level, range| range.cover?(position) }&.first || :global
  end
end
