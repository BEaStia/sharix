# frozen_string_literal: true

# Отправка контактов партнеров через Telegram после выполнения квеста
class SendQuestContactsJob < ApplicationJob
  queue_as :default

  def perform(partner_quest_id)
    partner_quest = PartnerQuest.find_by(id: partner_quest_id)
    return unless partner_quest&.status_completed?
    return unless partner_quest.partner.telegram_id.present?

    contacts = parse_contacts(partner_quest.response)
    return if contacts.empty?

    quest_type = partner_quest.quest.quest_type
    card_name = partner_quest.assigned_card&.name

    text = build_contacts_message(quest_type, card_name, contacts)

    bot = Telegram::Bot::Client.new(ENV.fetch('TELEGRAM_BOT_TOKEN', nil))
    bot.api.send_message(
      chat_id: partner_quest.partner.telegram_id,
      text: text,
      parse_mode: 'Markdown'
    )
  end

  private

  def parse_contacts(response)
    return [] unless response

    JSON.parse(response, symbolize_names: true)
  rescue JSON::ParserError
    []
  end

  def build_contacts_message(quest_type, card_name, contacts)
    header = case quest_type
             when 'collaboration'
               "🎉 *Квест выполнен!*\n\n" \
               "Вы придумали коллаборацию с «#{card_name}».\n" \
               "Вот контакты реальных партнеров из этой ниши:"
             when 'unconventional'
               "🎉 *Квест выполнен!*\n\n" \
               "Вы описали 3 гипотезы синергии с «#{card_name}».\n" \
               "Вот контакты партнеров для реализации:"
             else
               "🎉 *Квест выполнен!*\n\nВот ваши контакты:"
             end

    text = "#{header}\n\n"

    contacts.each_with_index do |contact, i|
      text += "#{i + 1}. *#{contact[:company_name]}*\n"
      text += "   📧 #{contact[:contact_email]}\n" if contact[:contact_email].present?
      text += "   💬 @#{contact[:telegram_username]}\n" if contact[:telegram_username].present?
      text += "   🏷 #{contact[:niches]&.join(', ')}\n" if contact[:niches]&.any?
      text += "\n"
    end

    text += "💡 Напишите им и предложите коллаборацию!"
    text
  end
end
