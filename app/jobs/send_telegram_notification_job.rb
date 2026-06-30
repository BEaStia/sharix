# frozen_string_literal: true

# Отправка уведомлений в Telegram
#
# Примеры использования:
#   SendTelegramNotificationJob.perform_later(partner.id, :quest_completed, { quest_title: 'Квест' })
#   SendTelegramNotificationJob.perform_later(partner.id, :new_match, { partner_name: 'Компания' })
#
class SendTelegramNotificationJob < ApplicationJob
  queue_as :notifications

  # Лимит Telegram API: 30 сообщений в секунду
  sidekiq_options throttle: { threshold: 25, period: 1.second }

  TEMPLATES = {
    quest_assigned: "🎯 Новый квест!\n\n%{quest_title}\n\nНаграда: %{reward} фишек",
    quest_completed: "✅ Квест выполнен!\n\n%{quest_title}\n+%{reward} фишек",
    quest_expired: "⏰ Квест истёк: %{quest_title}",
    new_match: "🔍 Найден партнёр!\n\n%{partner_name}\nСовместимость: %{compatibility}%",
    collaboration_proposed: "📤 Новое предложение коллаборации!\n\nОт: %{partner_name}\n%{title}",
    collaboration_accepted: "🤝 Коллаборация принята!\n\n%{title}\nС: %{partner_name}",
    collaboration_rejected: "❌ Коллаборация отклонена\n\n%{title}",
    game_starting: "🎮 Игра начинается!\n\nКод: %{join_code}\nУчастники: %{participants}",
    game_your_turn: "🎲 Ваш ход!\n\nИгра: %{game_name}",
    game_finished: "🏆 Игра завершена!\n\nВаш результат: %{chips} фишек\nМесто: %{place}",
    level_up: "🎉 Поздравляем!\n\nВы достигли уровня: %{level}\n+1 фишка",
    weekly_stats: "📊 Ваша статистика за неделю:\n\nКоллабораций: %{collaborations}\nКвестов: %{quests}\nФишек: %{chips}"
  }.freeze

  def perform(partner_id, notification_type, params = {})
    partner = Partner.find_by(id: partner_id)
    return unless partner&.telegram_id.present?

    template = TEMPLATES[notification_type.to_sym]
    return unless template

    message = format(template, params.symbolize_keys)
    send_message(partner.telegram_id, message)
  end

  private

  def send_message(chat_id, text)
    bot = Telegram::Bot::Client.new(ENV.fetch('TELEGRAM_BOT_TOKEN', nil))
    bot.api.send_message(chat_id: chat_id, text: text, parse_mode: 'HTML')
  rescue Telegram::Bot::Exceptions::ResponseError => e
    # Пользователь заблокировал бота
    Rails.logger.warn("Telegram send failed for #{chat_id}: #{e.message}")
  end
end
