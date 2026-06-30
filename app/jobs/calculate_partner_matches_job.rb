# frozen_string_literal: true

# Асинхронный расчёт совместимых партнёров
#
# Запускается после обновления профиля партнёра
# Кэширует результаты для быстрого доступа
#
class CalculatePartnerMatchesJob < ApplicationJob
  queue_as :default

  def perform(partner_id)
    partner = Partner.find_by(id: partner_id)
    return unless partner&.verified?

    # Рассчитываем совместимость со всеми активными партнёрами
    matches = PartnerMatcherService.call(partner, limit: 50)

    # Кэшируем результаты на 1 час
    cache_key = "partner_matches:#{partner_id}"
    Rails.cache.write(cache_key, matches, expires_in: 1.hour)

    # Отправляем уведомление о топ-3 партнёрах
    notify_about_matches(partner, matches[:matches].first(3))
  end

  private

  def notify_about_matches(partner, top_matches)
    return if top_matches.empty?

    best_match = top_matches.first
    SendTelegramNotificationJob.perform_later(
      partner.id,
      :new_match,
      partner_name: best_match[:partner].company_name,
      compatibility: (best_match[:total_score] * 100).round
    )
  end
end
