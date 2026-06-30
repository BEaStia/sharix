# frozen_string_literal: true

# Квест для партнера
class Quest < ApplicationRecord
  # Типы квестов:
  # collaboration - придумать коллаборацию с партнером из карточки
  # networking - написать потенциальному партнеру
  # unconventional - неочевидная коллаборация (3 гипотезы)
  enum :quest_type, { collaboration: 0, networking: 1, unconventional: 2 }, prefix: true
  enum :difficulty, { easy: 0, medium: 1, hard: 2 }, prefix: true

  belongs_to :target_niche, class_name: 'Niche', optional: true
  has_many :partner_quests, dependent: :destroy
  has_many :partners, through: :partner_quests
  has_many :collaborations, dependent: :nullify

  # Validations
  validates :title, presence: true
  validates :time_limit_minutes, numericality: { greater_than: 0 }
  validates :reward_chips, numericality: { greater_than_or_equal_to: 0 }

  # Scopes
  scope :active, -> { where(active: true) }
  scope :by_type, ->(type) { where(quest_type: type) }
  scope :by_difficulty, ->(diff) { where(difficulty: diff) }

  # Награды по сложности
  def self.default_rewards
    { easy: 1, medium: 2, hard: 3 }
  end

  def assign_to(partner, options = {})
    partner_quests.create!(
      partner: partner,
      assigned_partner: options[:assigned_partner],
      assigned_card: options[:assigned_card],
      status: :assigned,
      expires_at: Time.current + time_limit_minutes.minutes
    )
  end

  # Генерация квеста для партнера
  def self.generate_for(partner, quest_type: nil)
    quest_type ||= %i[collaboration networking unconventional].sample
    quest = active.by_type(quest_type).sample

    return nil unless quest

    options = case quest_type.to_sym
              when :collaboration
                { assigned_card: Card.draw_for_position(rand(1..40)) }
              when :networking
                potential_partner = Partner.verified
                                           .where.not(id: partner.id)
                                           .sample
                { assigned_partner: potential_partner }
              when :unconventional
                # Карточка из совершенно другой ниши
                other_niches = Niche.where.not(id: partner.niches.pluck(:id))
                card = Card.where(niche_id: other_niches.pluck(:id)).sample
                { assigned_card: card }
              end

    quest.assign_to(partner, options)
  end
end
