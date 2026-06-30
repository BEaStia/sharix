# frozen_string_literal: true

# Обработка завершения квеста
#
# Начисляет фишки, обновляет статистику, отправляет уведомления
#
class ProcessQuestCompletionJob < ApplicationJob
  queue_as :default

  def perform(partner_quest_id)
    partner_quest = PartnerQuest.find_by(id: partner_quest_id)
    return unless partner_quest&.completed?

    partner = partner_quest.partner
    quest = partner_quest.quest

    ActiveRecord::Base.transaction do
      # Начисляем фишки
      partner.add_chips!(quest.reward_chips)

      # Обновляем статистику
      partner.increment!(:completed_quests_count)

      # Проверяем достижения
      check_achievements(partner)
    end

    # Уведомляем партнёра
    SendTelegramNotificationJob.perform_later(
      partner.id,
      :quest_completed,
      quest_title: quest.title,
      reward: quest.reward_chips
    )

    # Пересчитываем рейтинг
    RecalculatePartnerRatingJob.perform_later(partner.id)
  end

  private

  def check_achievements(partner)
    # Проверяем достижение "Первый квест"
    if partner.completed_quests_count == 1
      grant_achievement(partner, 'first_quest')
    end

    # Проверяем достижение "10 квестов"
    if partner.completed_quests_count == 10
      grant_achievement(partner, 'quest_master')
      partner.add_chips!(5) # Бонусные фишки
    end
  end

  def grant_achievement(_partner, _achievement_key)
    # TODO: Implement achievements system
    Rails.logger.info("Achievement unlocked: #{_achievement_key}")
  end
end
