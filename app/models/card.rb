# frozen_string_literal: true

# Карточка для игры
#
# Каждый уровень содержит по 40 карточек партнеров:
# local (1-10):    психолог, нутрициолог, репетитор, массажист, фотограф...
# city (11-20):    кафе, кинотеатр, фитнес-центр, автомойка, салон красоты...
# federal (21-30): Сбер, Аэрофлот, МТС, Яндекс, Ozon...
# global (31-40):  Nike, Apple, Джонни Депп, Tesla, Netflix...
#
class Card < ApplicationRecord
  enum :level, { local: 0, city: 1, federal: 2, global: 3 }, prefix: true

  SPECIAL_TYPES = %w[
    neighbor_left
    neighbor_right
    moderator_choice
    free_choice
    swap_card
    double_chips
    extra_turn
    challenge
    team_collab
    wildcard
  ].freeze

  belongs_to :niche, optional: true
  has_many :collaborations, dependent: :nullify
  has_many :partner_quests, foreign_key: 'assigned_card_id', dependent: :nullify, inverse_of: :assigned_card

  # Validations
  validates :name, presence: true
  validates :special_type, inclusion: { in: SPECIAL_TYPES }, allow_nil: true

  # Scopes
  scope :by_level, ->(level) { where(level: level) }
  scope :regular, -> { where(special: false) }
  scope :special_cards, -> { where(special: true) }

  # Вытянуть карточку для позиции, исключая уже вытянутые
  def self.draw_for_position(position, excluded_ids: [])
    level = position_to_level(position)

    # 10% шанс вытянуть специальную карточку
    if rand < 0.1
      card = special_cards.where.not(id: excluded_ids).sample
      return card if card
    end

    # Обычная карточка по уровню
    card = by_level(level).regular.where.not(id: excluded_ids).sample

    # Если все карточки уровня вытянуты — сбрасываем исключения
    card || by_level(level).regular.sample
  end

  def self.position_to_level(position)
    case position
    when 1..10 then :local
    when 11..20 then :city
    when 21..30 then :federal
    else :global
    end
  end

  # Описание для специальной карточки
  def special_description
    case special_type
    when 'neighbor_left' then 'Придумайте коллаборацию с игроком слева от вас'
    when 'neighbor_right' then 'Придумайте коллаборацию с игроком справа от вас'
    when 'moderator_choice' then 'Модератор выбирает партнера для вашей коллаборации'
    when 'free_choice' then 'Выберите любого партнера для коллаборации'
    when 'swap_card' then 'Обменяйтесь карточками с любым другим игроком'
    when 'double_chips' then 'Удвоение фишек за этот ход при успешной коллаборации'
    when 'extra_turn' then 'Вы получаете дополнительный ход после этого'
    when 'challenge' then 'Вызов! Придумайте коллаборацию за 2 минуты вместо 5'
    when 'team_collab' then 'Командная коллаборация: объединитесь с соседями для общей идеи'
    when 'wildcard' then 'Джокер: придумайте коллаборацию с любой карточкой любого уровня'
    end
  end
end
