# frozen_string_literal: true

# Еженедельная рассылка статистики партнёрам
#
# Запускается по расписанию (понедельник утром)
#
class SendWeeklyStatsJob < ApplicationJob
  queue_as :low

  def perform
    Partner.verified.active.find_each do |partner|
      stats = calculate_weekly_stats(partner)
      next if stats[:total_activity].zero?

      SendTelegramNotificationJob.perform_later(
        partner.id,
        :weekly_stats,
        collaborations: stats[:collaborations],
        quests: stats[:quests],
        chips: stats[:chips_earned]
      )
    end
  end

  private

  def calculate_weekly_stats(partner)
    week_ago = 1.week.ago

    collaborations = partner.all_collaborations
                            .where('created_at > ?', week_ago)
                            .count

    quests = partner.partner_quests
                    .completed
                    .where('completed_at > ?', week_ago)
                    .count

    # Приблизительный расчёт заработанных фишек
    chips_earned = quests * 2 # Средняя награда за квест

    {
      collaborations: collaborations,
      quests: quests,
      chips_earned: chips_earned,
      total_activity: collaborations + quests
    }
  end
end
