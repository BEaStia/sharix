# frozen_string_literal: true

# Очистка истёкших квестов
#
# Запускается периодически (каждый час) через cron или sidekiq-scheduler
#
class CleanupExpiredQuestsJob < ApplicationJob
  queue_as :low

  def perform
    expired_count = 0

    PartnerQuest.active.find_each do |partner_quest|
      next unless partner_quest.expired?

      partner_quest.expire!
      expired_count += 1

      # Уведомляем партнёра
      SendTelegramNotificationJob.perform_later(
        partner_quest.partner_id,
        :quest_expired,
        quest_title: partner_quest.quest.title
      )
    end

    Rails.logger.info("[CleanupExpiredQuestsJob] Expired #{expired_count} quests")
  end
end
