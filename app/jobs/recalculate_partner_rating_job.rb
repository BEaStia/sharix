# frozen_string_literal: true

# Пересчёт рейтинга партнёра
#
# Учитывает:
# - Успешность коллабораций
# - Активность (квесты, игры)
# - Верификацию
# - Отзывы других партнёров
#
class RecalculatePartnerRatingJob < ApplicationJob
  queue_as :low

  def perform(partner_id)
    partner = Partner.find_by(id: partner_id)
    return unless partner

    new_rating = calculate_rating(partner)

    partner.update!(rating: new_rating)

    # Проверяем повышение уровня
    check_level_up(partner)
  end

  private

  def calculate_rating(partner)
    scores = []

    # Успешность коллабораций (0-5)
    if partner.total_collaborations_count.positive?
      collab_score = (partner.collaboration_success_rate / 20.0).clamp(0, 5)
      scores << collab_score
    end

    # Активность (0-5)
    activity_score = calculate_activity_score(partner)
    scores << activity_score

    # Верификация (+0.5)
    verification_bonus = partner.verified? ? 0.5 : 0

    # Базовый рейтинг для новых партнёров
    return 3.0 + verification_bonus if scores.empty?

    # Средний рейтинг + бонус верификации
    (scores.sum / scores.size + verification_bonus).clamp(0, 5).round(1)
  end

  def calculate_activity_score(partner)
    # Активность за последние 30 дней
    recent_quests = partner.partner_quests.where('created_at > ?', 30.days.ago).count
    recent_collabs = partner.all_collaborations.where('created_at > ?', 30.days.ago).count
    recent_games = partner.game_participants.where('created_at > ?', 30.days.ago).count

    total_activity = recent_quests + (recent_collabs * 2) + (recent_games * 3)

    # Нормализуем до 5
    [total_activity / 5.0, 5.0].min
  end

  def check_level_up(partner)
    new_level = determine_level(partner)
    return if partner.level == new_level

    old_level = partner.level
    partner.update!(level: new_level)

    # Уведомляем о повышении уровня
    if Partner.levels[new_level] > Partner.levels[old_level]
      partner.add_chips!(1)
      SendTelegramNotificationJob.perform_later(
        partner.id,
        :level_up,
        level: new_level.to_s.humanize
      )
    end
  end

  def determine_level(partner)
    chips = partner.chips_count
    collabs = partner.completed_collaborations_count

    if chips >= 100 || collabs >= 50
      :global
    elsif chips >= 50 || collabs >= 20
      :federal
    elsif chips >= 20 || collabs >= 5
      :city
    else
      :local
    end
  end
end
