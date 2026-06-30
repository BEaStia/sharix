# frozen_string_literal: true

# Квест, назначенный партнеру
class PartnerQuest < ApplicationRecord
  include AASM

  enum :status, { assigned: 0, in_progress: 1, completed: 2, failed: 3 }, prefix: true

  belongs_to :partner
  belongs_to :quest
  belongs_to :assigned_partner, class_name: 'Partner', optional: true
  belongs_to :assigned_card, class_name: 'Card', optional: true

  # Validations
  validates :hypotheses, length: { maximum: 5 }

  # AASM State Machine
  aasm column: :status, enum: true do
    state :assigned, initial: true
    state :in_progress
    state :completed
    state :failed

    event :start do
      transitions from: :assigned, to: :in_progress
      after { update!(started_at: Time.current) }
    end

    event :complete do
      transitions from: %i[assigned in_progress], to: :completed
      after do
        update!(completed_at: Time.current, chips_earned: quest.reward_chips)
        partner.add_chips!(quest.reward_chips)
        reward_with_contacts if should_send_contacts?
      end
    end

    event :fail do
      transitions from: %i[assigned in_progress], to: :failed
    end
  end

  # Scopes
  scope :active, -> { where(status: %i[assigned in_progress]) }
  scope :expired, -> { active.where('expires_at < ?', Time.current) }

  def expired?
    expires_at && expires_at < Time.current
  end

  def time_remaining
    return 0 if expired? || expires_at.nil?

    (expires_at - Time.current).to_i
  end

  def add_hypothesis(title:, description:)
    self.hypotheses ||= []
    return false if hypotheses.length >= 3

    hypotheses << { title: title, description: description }
    save
  end

  # Нужно ли отправлять контакты после завершения?
  def should_send_contacts?
    quest.quest_type_collaboration? || quest.quest_type_unconventional?
  end

  # Найти подходящих партнеров для вознаграждения контактами
  def find_reward_partners
    if assigned_card&.niche
      # Партнеры из ниши карточки
      partners = Partner.verified
                        .active
                        .in_niches([assigned_card.niche_id])
                        .where.not(id: partner.id)
                        .limit(3)

      # Если мало партнеров в этой нише — расширяем на смежные
      if partners.count < 2
        parent_id = assigned_card.niche.parent_id
        if parent_id
          sibling_niche_ids = Niche.where(parent_id: parent_id).pluck(:id)
          partners = Partner.verified
                            .active
                            .in_niches(sibling_niche_ids)
                            .where.not(id: partner.id)
                            .limit(3)
        end
      end

      partners
    else
      # Если нет карточки — подбираем по совместимости
      Partner.verified.active.where.not(id: partner.id).limit(3)
    end
  end

  private

  # Вознаграждение контактами: сохраняем и отправляем через Telegram
  def reward_with_contacts
    potential_partners = find_reward_partners
    return if potential_partners.empty?

    contacts = potential_partners.map do |p|
      {
        company_name: p.company_name,
        contact_email: p.contact_email,
        telegram_username: p.telegram_username,
        niches: p.niches.pluck(:name),
        level: p.level
      }
    end

    update!(response: contacts.to_json)

    # Отправляем контакты через Telegram если есть telegram_id
    SendQuestContactsJob.perform_later(id) if partner.telegram_id.present?
  end
end
