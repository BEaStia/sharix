# frozen_string_literal: true

# Сервис для обработки Telegram бота
#
# Команды:
# /start - регистрация/вход
# /verify - верификация бизнеса (анкета)
# /profile - мой профиль
# /quest - получить квест
# /find - найти партнера
# /game - присоединиться к игре
# /collab - мои коллаборации
# /help - справка
#
# Верификация (пошаговая анкета):
# 1. Название компании
# 2. Сайт компании
# 3. ИНН
# 4. Контакт (телефон/email)
# 5. Ниша (выбор из списка)
# 6. Бюджет на коллаборации
# 7. Гео (город/регион)
# 8. KPI: средний чек
# 9. KPI: NPS
# 10. KPI: цикл сделки (дней)
#
class TelegramBotService < ApplicationService
  COMMANDS = {
    '/start' => :handle_start,
    '/verify' => :handle_verify,
    '/profile' => :handle_profile,
    '/quest' => :handle_quest,
    '/find' => :handle_find,
    '/game' => :handle_game,
    '/collab' => :handle_collab,
    '/help' => :handle_help
  }.freeze

  # Шаги верификации
  VERIFY_STEPS = %i[
    company_name
    website
    inn
    contact_info
    niche
    budget
    geo
    kpi_average_check
    kpi_nps
    kpi_deal_cycle
  ].freeze

  CACHE_PREFIX = 'telegram'
  CACHE_TTL = 30.minutes

  def initialize(params)
    @params = params
    @message = params.dig('message')
    @callback_query = params.dig('callback_query')
    @chat_id = @message&.dig('chat', 'id') || @callback_query&.dig('message', 'chat', 'id')
    @user_id = @message&.dig('from', 'id') || @callback_query&.dig('from', 'id')
    @text = @message&.dig('text')
  end

  def self.process(params)
    new(params).call
  end

  def call
    return handle_callback if @callback_query

    return unless @message

    # Проверяем, идёт ли процесс верификации
    if @text && current_verify_step
      handle_verify_step(@text.strip)
      return
    end

    # Обработка ввода названия компании после /start (legacy)
    if @text && pending_registration?
      handle_registration_company_name(@text)
      return
    end

    return unless @text

    command = @text.split(' ').first
    handler = COMMANDS[command]

    if handler
      send(handler)
    else
      handle_unknown
    end
  end

  private

  # ============================================================
  # КОМАНДЫ
  # ============================================================

  def handle_start
    partner = find_or_create_partner

    if partner.persisted? && !pending_registration?
      send_message(
        "👋 Добро пожаловать в Коллабикс!\n\n" \
        "Ваш профиль: #{partner.company_name}\n" \
        "Уровень: #{partner.level}\n" \
        "Фишки: #{partner.chips_count}\n\n" \
        "#{partner.verified ? '✅ Верифицирован' : '⚠️ Пройдите верификацию: /verify'}\n\n" \
        "Используйте /help для списка команд."
      )
    else
      unless partner.persisted?
        partner.save!
        set_pending_registration
      end
      send_message(
        "👋 Добро пожаловать в Коллабикс!\n\n" \
        "Для регистрации введите название вашей компании:",
        reply_markup: { force_reply: true }
      )
    end
  end

  def handle_registration_company_name(text)
    partner = find_partner
    unless partner
      clear_pending_registration
      send_message("❌ Сессия истекла. Нажмите /start для регистрации.")
      return
    end

    company_name = text.to_s.strip
    if company_name.blank?
      send_message("Введите непустое название компании:")
      return
    end

    partner.update!(company_name: company_name)
    clear_pending_registration
    send_message(
      "✅ Профиль создан!\n\n" \
      "🏢 #{partner.company_name}\n\n" \
      "Пройдите верификацию для полного доступа: /verify\n" \
      "Или используйте /help для списка команд."
    )
  end

  # ============================================================
  # ВЕРИФИКАЦИЯ (пошаговая анкета)
  # ============================================================

  def handle_verify
    partner = find_partner
    return send_auth_required unless partner

    if partner.verified?
      send_message("✅ Ваш бизнес уже верифицирован!")
      return
    end

    # Начинаем процесс верификации
    set_verify_step(:company_name)
    set_verify_data({})

    send_message(
      "📋 *Верификация бизнеса*\n\n" \
      "Ответьте на 10 вопросов для получения статуса верифицированного партнера.\n" \
      "Это откроет полный доступ к платформе.\n\n" \
      "Шаг 1/10\n" \
      "🏢 *Введите название компании:*",
      parse_mode: 'Markdown'
    )
  end

  def handle_verify_step(text)
    partner = find_partner
    return send_auth_required unless partner

    step = current_verify_step
    data = current_verify_data

    case step
    when :company_name
      data[:company_name] = text
      set_verify_data(data)
      advance_verify_step(:website)
      send_message(
        "✅ Компания: *#{text}*\n\n" \
        "Шаг 2/10\n" \
        "🌐 *Введите сайт компании* (или «нет» если нет сайта):",
        parse_mode: 'Markdown'
      )

    when :website
      data[:website] = text == 'нет' ? nil : text
      set_verify_data(data)
      advance_verify_step(:inn)
      send_message(
        "Шаг 3/10\n" \
        "🔢 *Введите ИНН* (или «нет» для самозанятых):",
        parse_mode: 'Markdown'
      )

    when :inn
      data[:inn] = text == 'нет' ? nil : text
      set_verify_data(data)
      advance_verify_step(:contact_info)
      send_message(
        "Шаг 4/10\n" \
        "📞 *Контакт для обратной связи* (телефон или email):",
        parse_mode: 'Markdown'
      )

    when :contact_info
      data[:contact_info] = text
      set_verify_data(data)
      advance_verify_step(:niche)

      # Показываем список ниш с кнопками
      niches = Niche.where(parent_id: nil).order(:name)
      buttons = niches.each_slice(2).map do |pair|
        pair.map { |n| { text: n.name, callback_data: "verify_niche_#{n.id}" } }
      end

      send_message(
        "Шаг 5/10\n" \
        "🏷 *Выберите основную нишу:*",
        parse_mode: 'Markdown',
        reply_markup: { inline_keyboard: buttons }
      )

    when :niche
      # Если пришел текст вместо кнопки — ищем нишу по имени
      niche = Niche.where('LOWER(name) = ?', text.downcase).first
      if niche
        data[:niche_id] = niche.id
        data[:niche_name] = niche.name
        set_verify_data(data)
        advance_verify_step(:budget)
        send_message(
          "✅ Ниша: *#{niche.name}*\n\n" \
          "Шаг 6/10\n" \
          "💰 *Бюджет на коллаборации (₽/мес):*\n" \
          "Введите число или выберите:",
          parse_mode: 'Markdown',
          reply_markup: {
            inline_keyboard: [
              [
                { text: 'До 10 000 ₽', callback_data: 'verify_budget_10000' },
                { text: '10-50 000 ₽', callback_data: 'verify_budget_50000' }
              ],
              [
                { text: '50-200 000 ₽', callback_data: 'verify_budget_200000' },
                { text: '200 000+ ₽', callback_data: 'verify_budget_500000' }
              ]
            ]
          }
        )
      else
        send_message("Ниша не найдена. Выберите из кнопок выше или введите название ниши:")
      end

    when :budget
      budget = text.gsub(/[^\d]/, '').to_i
      if budget.positive?
        data[:budget] = budget
        set_verify_data(data)
        advance_verify_step(:geo)
        send_message(
          "Шаг 7/10\n" \
          "📍 *Город/регион работы:*",
          parse_mode: 'Markdown'
        )
      else
        send_message("Введите числовое значение бюджета (например: 50000):")
      end

    when :geo
      data[:geo] = text
      set_verify_data(data)
      advance_verify_step(:kpi_average_check)
      send_message(
        "Шаг 8/10\n" \
        "📊 *KPI: Средний чек (₽):*\n" \
        "Введите средний чек вашей услуги/товара:",
        parse_mode: 'Markdown'
      )

    when :kpi_average_check
      check = text.gsub(/[^\d]/, '').to_i
      if check.positive?
        data[:kpi_average_check] = check
        set_verify_data(data)
        advance_verify_step(:kpi_nps)
        send_message(
          "Шаг 9/10\n" \
          "📊 *KPI: NPS клиентов (0-100):*\n" \
          "Если не знаете — введите «нет»:",
          parse_mode: 'Markdown'
        )
      else
        send_message("Введите числовое значение среднего чека:")
      end

    when :kpi_nps
      if text == 'нет'
        data[:kpi_nps] = nil
      else
        nps = text.to_i
        data[:kpi_nps] = nps.clamp(0, 100)
      end
      set_verify_data(data)
      advance_verify_step(:kpi_deal_cycle)
      send_message(
        "Шаг 10/10\n" \
        "📊 *KPI: Цикл сделки (дней):*\n" \
        "Сколько дней от первого контакта до оплаты?\n" \
        "Если не знаете — введите «нет»:",
        parse_mode: 'Markdown'
      )

    when :kpi_deal_cycle
      if text == 'нет'
        data[:kpi_deal_cycle] = nil
      else
        days = text.to_i
        data[:kpi_deal_cycle] = days if days.positive?
      end
      set_verify_data(data)

      # Завершаем верификацию
      complete_verification(partner, data)
    end
  end

  def complete_verification(partner, data)
    # Обновляем профиль партнера
    partner.update!(
      company_name: data[:company_name] || partner.company_name,
      website: data[:website],
      inn: data[:inn],
      contact_email: data[:contact_info] || partner.contact_email,
      collaboration_budget: data[:budget],
      verified: true
    )

    # Привязываем нишу
    if data[:niche_id]
      niche = Niche.find_by(id: data[:niche_id])
      partner.partner_niches.find_or_create_by!(niche: niche, primary: true) if niche
    end

    # Привязываем гео
    if data[:geo].present?
      location = Location.where('LOWER(name) = ?', data[:geo].downcase).first
      location ||= Location.create!(name: data[:geo], location_type: :city)
      partner.partner_locations.find_or_create_by!(location: location, primary: true)
    end

    # Создаем KPI запись
    if data[:kpi_average_check] || data[:kpi_nps] || data[:kpi_deal_cycle]
      partner.partner_kpis.create!(
        average_check: data[:kpi_average_check],
        nps_score: data[:kpi_nps],
        deal_cycle_days: data[:kpi_deal_cycle],
        recorded_at: Time.current
      )
    end

    # Очищаем состояние верификации
    clear_verify_state

    # Отправляем подтверждение
    summary = "✅ *Верификация пройдена!*\n\n"
    summary += "🏢 #{data[:company_name]}\n"
    summary += "🌐 #{data[:website]}\n" if data[:website]
    summary += "🔢 ИНН: #{data[:inn]}\n" if data[:inn]
    summary += "📞 #{data[:contact_info]}\n"
    summary += "🏷 #{data[:niche_name]}\n" if data[:niche_name]
    summary += "💰 Бюджет: #{number_to_currency(data[:budget])}\n" if data[:budget]
    summary += "📍 #{data[:geo]}\n" if data[:geo]
    summary += "\n📊 *KPI:*\n"
    summary += "• Средний чек: #{number_to_currency(data[:kpi_average_check])}\n" if data[:kpi_average_check]
    summary += "• NPS: #{data[:kpi_nps]}\n" if data[:kpi_nps]
    summary += "• Цикл сделки: #{data[:kpi_deal_cycle]} дн.\n" if data[:kpi_deal_cycle]
    summary += "\nТеперь вы можете:\n"
    summary += "🎯 /quest — получить квест\n"
    summary += "🔍 /find — найти партнера\n"
    summary += "🎮 /game — присоединиться к игре"

    send_message(summary, parse_mode: 'Markdown')
  end

  # ============================================================
  # ПРОФИЛЬ
  # ============================================================

  def handle_profile
    partner = find_partner
    return send_auth_required unless partner

    kpi = partner.current_kpi

    text = "📊 *Ваш профиль*\n\n" \
           "🏢 #{partner.company_name}\n" \
           "📍 Уровень: #{level_emoji(partner.level)} #{partner.level}\n" \
           "⭐ Рейтинг: #{partner.rating}/5\n" \
           "🎮 Фишки: #{partner.chips_count}\n" \
           "✅ Верификация: #{partner.verified ? 'Да' : 'Нет (/verify)'}\n\n"

    if partner.niches.any?
      text += "🏷 Ниши: #{partner.niches.pluck(:name).join(', ')}\n"
    end

    if partner.locations.any?
      text += "📍 Гео: #{partner.locations.pluck(:name).join(', ')}\n"
    end

    if kpi
      text += "\n📈 *KPI:*\n" \
              "• Средний чек: #{number_to_currency(kpi.average_check)}\n" \
              "• NPS: #{kpi.nps_score}\n" \
              "• Цикл сделки: #{kpi.deal_cycle_days} дн.\n" \
              "• Клиентов/мес: #{kpi.monthly_clients}\n"
    end

    text += "\n📊 *Коллаборации:*\n" \
            "• Всего: #{partner.total_collaborations_count}\n" \
            "• Успешных: #{partner.completed_collaborations_count}"

    send_message(text, parse_mode: 'Markdown')
  end

  # ============================================================
  # КВЕСТЫ
  # ============================================================

  def handle_quest
    partner = find_partner
    return send_auth_required unless partner

    # Проверяем активный квест
    active_quest = partner.partner_quests.active.first
    if active_quest
      remaining = active_quest.time_remaining
      send_message(
        "🎯 У вас есть активный квест!\n\n" \
        "*#{active_quest.quest.title}*\n" \
        "⏱ Осталось: #{remaining / 60} мин #{remaining % 60} сек\n\n" \
        "#{active_quest.quest.instructions}",
        parse_mode: 'Markdown',
        reply_markup: quest_action_keyboard(active_quest)
      )
      return
    end

    # Предлагаем выбрать тип квеста
    send_message(
      "🎯 *Выберите тип квеста:*\n\n" \
      "🤝 *Коллаборация* — придумайте коллаборацию с партнером из карточки\n" \
      "   → После выполнения: контакты реальных партнеров\n\n" \
      "💬 *Нетворкинг* — напишите потенциальному партнеру\n" \
      "   → Награда за установление контакта\n\n" \
      "🔮 *Неочевидная коллаборация* — коллаборация с компанией из другой сферы\n" \
      "   → Опишите 3 гипотезы синергии → контакты партнеров",
      parse_mode: 'Markdown',
      reply_markup: {
        inline_keyboard: [
          [{ text: '🤝 Коллаборация', callback_data: 'quest_type_collaboration' }],
          [{ text: '💬 Нетворкинг', callback_data: 'quest_type_networking' }],
          [{ text: '🔮 Неочевидная', callback_data: 'quest_type_unconventional' }],
          [{ text: '🎲 Случайный', callback_data: 'quest_type_random' }]
        ]
      }
    )
  end

  def generate_quest_for_type(quest_type)
    partner = find_partner
    return send_auth_required unless partner

    result = QuestGeneratorService.call(partner, quest_type: quest_type)

    if result[:error]
      send_message("❌ #{result[:error]}")
      return
    end

    pq = result[:partner_quest]
    assignment = result[:assignment]

    text = "🎯 *Новый квест!*\n\n" \
           "*#{pq.quest.title}*\n" \
           "Сложность: #{difficulty_emoji(pq.quest.difficulty)}\n" \
           "Награда: #{pq.quest.reward_chips} 🪙\n" \
           "Время: #{pq.quest.time_limit_minutes} мин\n\n" \
           "#{assignment[:instructions]}\n\n"

    if assignment[:card]
      text += "🃏 Карточка: *#{assignment[:card][:name]}*\n"
      text += "Ниша: #{assignment[:card][:niche]}\n" if assignment[:card][:niche]
    end

    if assignment[:partner]
      text += "👤 Партнер: *#{assignment[:partner][:company_name]}*\n"
      text += "💬 @#{assignment[:partner][:telegram_username]}\n" if assignment[:partner][:telegram_username]
    end

    # Для нетворкинга — добавляем подсказки для начала общения
    if assignment[:conversation_starters]&.any?
      text += "\n💡 *Варианты начала разговора:*\n"
      assignment[:conversation_starters].each_with_index do |starter, i|
        text += "#{i + 1}. #{starter}\n"
      end
    end

    # Для unconventional — шаблон гипотез
    if assignment[:hypotheses_template]
      text += "\n📝 *Опишите 3 гипотезы:*\n"
      assignment[:hypotheses_template].each_with_index do |h, i|
        text += "#{i + 1}. *#{h[:title]}*: #{h[:hint]}\n"
      end
    end

    if assignment[:reward_type] == 'contacts'
      text += "\n🎁 *Награда:* #{assignment[:reward_description]}"
    end

    send_message(text, parse_mode: 'Markdown', reply_markup: quest_action_keyboard(pq))
  end

  # ============================================================
  # ПОИСК ПАРТНЕРА
  # ============================================================

  def handle_find
    partner = find_partner
    return send_auth_required unless partner

    result = PartnerMatcherService.call(partner, limit: 5)

    if result[:matches].empty?
      send_message("🔍 Подходящих партнеров пока не найдено.\n\nПопробуйте позже, когда на платформе будет больше участников.")
      return
    end

    text = "🔍 *Топ-5 партнеров для вас:*\n\n"

    result[:matches].each_with_index do |match, index|
      p = match[:partner]
      text += "#{index + 1}. *#{p.company_name}*\n" \
              "   📍 #{p.level} | ⭐ #{p.rating}\n" \
              "   🎯 Совместимость: #{(match[:total_score] * 100).round}%\n" \
              "   💰 ROI: #{match[:roi][:value].round}%\n\n"
    end

    send_message(text, parse_mode: 'Markdown', reply_markup: find_keyboard(result[:matches]))
  end

  # ============================================================
  # ИГРА
  # ============================================================

  def handle_game
    partner = find_partner
    return send_auth_required unless partner

    games = GameSession.status_waiting.limit(5)

    if games.empty?
      send_message(
        "🎮 Нет доступных игр.\n\nСоздайте новую игру на платформе!",
        reply_markup: {
          inline_keyboard: [
            [{ text: '🌐 Открыть платформу', url: 'https://clb.igor-pavlov.ru/game' }]
          ]
        }
      )
      return
    end

    text = "🎮 *Доступные игры:*\n\n"

    games.each do |game|
      text += "• *#{game.name || 'Игра'}*\n" \
              "  Код: `#{game.join_code}`\n" \
              "  Участники: #{game.game_participants.count}/#{game.max_participants}\n\n"
    end

    send_message(text, parse_mode: 'Markdown', reply_markup: game_keyboard(games))
  end

  # ============================================================
  # КОЛЛАБОРАЦИИ
  # ============================================================

  def handle_collab
    partner = find_partner
    return send_auth_required unless partner

    collabs = partner.all_collaborations.order(created_at: :desc).limit(5)

    if collabs.empty?
      send_message(
        "📋 У вас пока нет коллабораций.\n\n" \
        "🎯 /quest — получите квест для первой коллаборации\n" \
        "🔍 /find — найдите подходящего партнера"
      )
      return
    end

    text = "📋 *Ваши коллаборации:*\n\n"

    collabs.each do |collab|
      other = collab.initiator_id == partner.id ? collab.target : collab.initiator
      text += "• *#{collab.title.truncate(30)}*\n" \
              "  С: #{other&.company_name || 'Не указан'}\n" \
              "  Статус: #{status_emoji(collab.status)} #{collab.status}\n" \
              "  ROI: #{collab.estimated_roi&.round || '?'}%\n\n"
    end

    send_message(text, parse_mode: 'Markdown')
  end

  # ============================================================
  # СПРАВКА
  # ============================================================

  def handle_help
    text = "🤖 *Команды Коллабикс:*\n\n" \
           "/start - Регистрация/вход\n" \
           "/verify - Верификация бизнеса (анкета)\n" \
           "/profile - Мой профиль и KPI\n" \
           "/quest - Получить квест\n" \
           "/find - Найти партнера\n" \
           "/game - Игровые сессии\n" \
           "/collab - Мои коллаборации\n" \
           "/help - Эта справка\n\n" \
           "🎯 *Типы квестов:*\n" \
           "🤝 Коллаборация — придумай коллаборацию → получи контакты\n" \
           "💬 Нетворкинг — напиши партнеру → заработай фишки\n" \
           "🔮 Неочевидная — 3 гипотезы синергии → контакты\n\n" \
           "🌐 Полная версия: clb.igor-pavlov.ru"

    send_message(text, parse_mode: 'Markdown')
  end

  def handle_unknown
    send_message("🤔 Неизвестная команда. Используйте /help для списка команд.")
  end

  # ============================================================
  # CALLBACK ОБРАБОТКА
  # ============================================================

  def handle_callback
    data = @callback_query['data']
    answer_callback

    case data
    when /^join_game_(.+)$/
      join_game(::Regexp.last_match(1))
    when /^view_partner_(.+)$/
      view_partner(::Regexp.last_match(1))
    when /^verify_niche_(.+)$/
      handle_verify_niche_callback(::Regexp.last_match(1))
    when /^verify_budget_(\d+)$/
      handle_verify_budget_callback(::Regexp.last_match(1).to_i)
    when /^quest_type_(.+)$/
      handle_quest_type_callback(::Regexp.last_match(1))
    when /^complete_quest_(.+)$/
      send_message(
        "📝 Отправьте описание вашей коллаборации текстом.\n\n" \
        "Для квестов типа «неочевидная коллаборация» опишите 3 гипотезы:\n" \
        "1. Совместный продукт: ...\n" \
        "2. Обмен аудиторией: ...\n" \
        "3. Совместный контент: ..."
      )
    end
  end

  def handle_verify_niche_callback(niche_id)
    niche = Niche.find_by(id: niche_id)
    return unless niche

    data = current_verify_data
    data[:niche_id] = niche.id
    data[:niche_name] = niche.name
    set_verify_data(data)
    advance_verify_step(:budget)

    send_message(
      "✅ Ниша: *#{niche.name}*\n\n" \
      "Шаг 6/10\n" \
      "💰 *Бюджет на коллаборации (₽/мес):*\n" \
      "Введите число или выберите:",
      parse_mode: 'Markdown',
      reply_markup: {
        inline_keyboard: [
          [
            { text: 'До 10 000 ₽', callback_data: 'verify_budget_10000' },
            { text: '10-50 000 ₽', callback_data: 'verify_budget_50000' }
          ],
          [
            { text: '50-200 000 ₽', callback_data: 'verify_budget_200000' },
            { text: '200 000+ ₽', callback_data: 'verify_budget_500000' }
          ]
        ]
      }
    )
  end

  def handle_verify_budget_callback(budget)
    data = current_verify_data
    data[:budget] = budget
    set_verify_data(data)
    advance_verify_step(:geo)

    send_message(
      "✅ Бюджет: #{number_to_currency(budget)}\n\n" \
      "Шаг 7/10\n" \
      "📍 *Город/регион работы:*",
      parse_mode: 'Markdown'
    )
  end

  def handle_quest_type_callback(type)
    case type
    when 'random'
      generate_quest_for_type(nil)
    else
      generate_quest_for_type(type)
    end
  end

  # ============================================================
  # ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
  # ============================================================

  def find_partner
    Partner.find_by(telegram_id: @user_id.to_s)
  end

  def pending_registration?
    Rails.cache.read("#{CACHE_PREFIX}:registration:#{@user_id}").present?
  end

  def set_pending_registration
    Rails.cache.write("#{CACHE_PREFIX}:registration:#{@user_id}", true, expires_in: CACHE_TTL)
  end

  def clear_pending_registration
    Rails.cache.delete("#{CACHE_PREFIX}:registration:#{@user_id}")
  end

  # Verify state management
  def current_verify_step
    step = Rails.cache.read("#{CACHE_PREFIX}:verify_step:#{@user_id}")
    step.is_a?(String) || step.is_a?(Symbol) ? step.to_sym : nil
  end

  def set_verify_step(step)
    Rails.cache.write("#{CACHE_PREFIX}:verify_step:#{@user_id}", step.to_s, expires_in: CACHE_TTL)
  end

  def advance_verify_step(next_step)
    set_verify_step(next_step)
  end

  def current_verify_data
    Rails.cache.read("#{CACHE_PREFIX}:verify_data:#{@user_id}") || {}
  end

  def set_verify_data(data)
    Rails.cache.write("#{CACHE_PREFIX}:verify_data:#{@user_id}", data, expires_in: CACHE_TTL)
  end

  def clear_verify_state
    Rails.cache.delete("#{CACHE_PREFIX}:verify_step:#{@user_id}")
    Rails.cache.delete("#{CACHE_PREFIX}:verify_data:#{@user_id}")
  end

  def find_or_create_partner
    Partner.find_or_initialize_by(telegram_id: @user_id.to_s) do |p|
      username = @message&.dig('from', 'username')
      p.telegram_username = username
      p.contact_email = "tg_#{@user_id}@clb.igor-pavlov.ru"
      p.company_name = @message&.dig('from', 'first_name') || 'Новый партнер'
      p.password = SecureRandom.hex(16)
    end
  end

  def send_auth_required
    send_message(
      "❌ Вы не зарегистрированы.\n\nИспользуйте /start для регистрации."
    )
  end

  def send_message(text, **options)
    bot.api.send_message(
      chat_id: @chat_id,
      text: text,
      **options
    )
  end

  def answer_callback(text = nil)
    bot.api.answer_callback_query(
      callback_query_id: @callback_query['id'],
      text: text
    )
  end

  def bot
    @bot ||= Telegram::Bot::Client.new(ENV.fetch('TELEGRAM_BOT_TOKEN', nil))
  end

  # Emoji helpers
  def level_emoji(level)
    { 'local' => '🏠', 'city' => '🏙', 'federal' => '🇷🇺', 'global' => '🌍' }[level] || '📍'
  end

  def difficulty_emoji(difficulty)
    { 'easy' => '🟢', 'medium' => '🟡', 'hard' => '🔴' }[difficulty] || '⚪'
  end

  def status_emoji(status)
    {
      'draft' => '📝', 'proposed' => '📤', 'negotiating' => '💬',
      'agreed' => '🤝', 'completed' => '✅', 'rejected' => '❌'
    }[status] || '⚪'
  end

  def number_to_currency(amount)
    return '?' unless amount

    "#{amount.to_i.to_s.reverse.gsub(/(\d{3})(?=\d)/, '\\1 ').reverse} ₽"
  end

  # Keyboards
  def quest_action_keyboard(partner_quest)
    {
      inline_keyboard: [
        [{ text: '✅ Завершить квест', callback_data: "complete_quest_#{partner_quest.id}" }]
      ]
    }
  end

  def find_keyboard(matches)
    buttons = matches.first(3).map do |match|
      [{ text: "👤 #{match[:partner].company_name.truncate(20)}", callback_data: "view_partner_#{match[:partner].id}" }]
    end
    { inline_keyboard: buttons }
  end

  def game_keyboard(games)
    buttons = games.map do |game|
      [{ text: "🎮 #{game.join_code}", callback_data: "join_game_#{game.id}" }]
    end
    { inline_keyboard: buttons }
  end

  # Game & partner actions
  def join_game(game_id)
    partner = find_partner
    return send_auth_required unless partner

    game = GameSession.find_by(id: game_id)
    unless game
      send_message("❌ Игра не найдена.")
      return
    end

    if game.add_participant(partner)
      send_message("✅ Вы присоединились к игре!\n\nКод: #{game.join_code}")
    else
      send_message("❌ Не удалось присоединиться (игра заполнена или уже началась).")
    end
  end

  def view_partner(partner_id)
    partner = find_partner
    return send_auth_required unless partner

    target = Partner.find_by(id: partner_id)
    unless target
      send_message("❌ Партнер не найден.")
      return
    end

    compatibility = CompatibilityCalculatorService.call(partner, target)

    text = "👤 *#{target.company_name}*\n\n" \
           "📍 Уровень: #{level_emoji(target.level)} #{target.level}\n" \
           "⭐ Рейтинг: #{target.rating}/5\n" \
           "✅ Верификация: #{target.verified ? 'Да' : 'Нет'}\n\n" \
           "🎯 *Совместимость: #{compatibility[:percentage].round}%*\n" \
           "• Ниши: #{(compatibility[:details][:niche_match] * 100).round}%\n" \
           "• География: #{(compatibility[:details][:geo_match] * 100).round}%\n" \
           "• KPI: #{(compatibility[:details][:kpi_match] * 100).round}%\n" \
           "• Услуги: #{(compatibility[:details][:service_complementarity] * 100).round}%\n\n" \
           "💡 #{compatibility[:recommendation][:message]}"

    send_message(text, parse_mode: 'Markdown')
  end
end
