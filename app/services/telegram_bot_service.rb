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
      verification = partner.verified ? bot_t('start.verified_ok') : bot_t('start.verified_prompt')
      send_message(
        bot_t(
          'start.welcome_existing',
          company_name: partner.company_name,
          level: partner.level,
          chips: partner.chips_count,
          verification: verification
        )
      )
    else
      unless partner.persisted?
        partner.save!
        set_pending_registration
      end
      send_message(bot_t('start.registration_prompt'), reply_markup: { force_reply: true })
    end
  end

  def handle_registration_company_name(text)
    partner = find_partner
    unless partner
      clear_pending_registration
      send_message(bot_t('start.session_expired'))
      return
    end

    company_name = text.to_s.strip
    if company_name.blank?
      send_message(bot_t('start.empty_company_name'))
      return
    end

    partner.update!(company_name: company_name)
    clear_pending_registration
    send_message(bot_t('start.profile_created', company_name: partner.company_name))
  end

  # ============================================================
  # ВЕРИФИКАЦИЯ (пошаговая анкета)
  # ============================================================

  def handle_verify
    partner = find_partner
    return send_auth_required unless partner

    if partner.verified?
      send_message(bot_t('verify.already_verified'))
      return
    end

    # Начинаем процесс верификации
    set_verify_step(:company_name)
    set_verify_data({})

    send_message(bot_t('verify.title'), parse_mode: 'Markdown')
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
      send_message(bot_t('verify.company_received', company_name: text), parse_mode: 'Markdown')

    when :website
      data[:website] = text == 'нет' ? nil : text
      set_verify_data(data)
      advance_verify_step(:inn)
      send_message(bot_t('verify.website'), parse_mode: 'Markdown')

    when :inn
      data[:inn] = text == 'нет' ? nil : text
      set_verify_data(data)
      advance_verify_step(:contact_info)
      send_message(bot_t('verify.inn'), parse_mode: 'Markdown')

    when :contact_info
      data[:contact_info] = text
      set_verify_data(data)
      advance_verify_step(:niche)

      # Показываем список ниш с кнопками
      niches = Niche.where(parent_id: nil).order(:name)
      buttons = niches.each_slice(2).map do |pair|
        pair.map { |n| { text: n.name, callback_data: "verify_niche_#{n.id}" } }
      end

      send_message(bot_t('verify.niche'), parse_mode: 'Markdown', reply_markup: { inline_keyboard: buttons })

    when :niche
      # Если пришел текст вместо кнопки — ищем нишу по имени
      niche = Niche.where('LOWER(name) = ?', text.downcase).first
      if niche
        data[:niche_id] = niche.id
        data[:niche_name] = niche.name
        set_verify_data(data)
        advance_verify_step(:budget)
        send_message(
          bot_t('verify.budget', niche_name: niche.name),
          parse_mode: 'Markdown',
          reply_markup: {
            inline_keyboard: [
              [
                { text: bot_t('verify.budget_10000'), callback_data: 'verify_budget_10000' },
                { text: bot_t('verify.budget_50000'), callback_data: 'verify_budget_50000' }
              ],
              [
                { text: bot_t('verify.budget_200000'), callback_data: 'verify_budget_200000' },
                { text: bot_t('verify.budget_500000'), callback_data: 'verify_budget_500000' }
              ]
            ]
          }
        )
      else
        send_message(bot_t('verify.niche_not_found'))
      end

    when :budget
      budget = text.gsub(/[^\d]/, '').to_i
      if budget.positive?
        data[:budget] = budget
        set_verify_data(data)
        advance_verify_step(:geo)
        send_message(bot_t('verify.geo'), parse_mode: 'Markdown')
      else
        send_message(bot_t('verify.invalid_budget'))
      end

    when :geo
      data[:geo] = text
      set_verify_data(data)
      advance_verify_step(:kpi_average_check)
      send_message(bot_t('verify.kpi_average_check'), parse_mode: 'Markdown')

    when :kpi_average_check
      check = text.gsub(/[^\d]/, '').to_i
      if check.positive?
        data[:kpi_average_check] = check
        set_verify_data(data)
        advance_verify_step(:kpi_nps)
        send_message(bot_t('verify.kpi_nps'), parse_mode: 'Markdown')
      else
        send_message(bot_t('verify.invalid_avg_check'))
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
      send_message(bot_t('verify.kpi_deal_cycle'), parse_mode: 'Markdown')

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
    send_message(
      bot_t(
        'verify.completed',
        company_name: data[:company_name],
        website_line: data[:website] ? "🌐 #{data[:website]}\n" : '',
        inn_line: data[:inn] ? "🔢 ИНН: #{data[:inn]}\n" : '',
        contact_info: data[:contact_info],
        niche_line: data[:niche_name] ? "🏷 #{data[:niche_name]}\n" : '',
        budget_line: data[:budget] ? "💰 Бюджет: #{number_to_currency(data[:budget])}\n" : '',
        geo_line: data[:geo] ? "📍 #{data[:geo]}\n" : '',
        avg_check_line: data[:kpi_average_check] ? "• Средний чек: #{number_to_currency(data[:kpi_average_check])}\n" : '',
        nps_line: data[:kpi_nps] ? "• NPS: #{data[:kpi_nps]}\n" : '',
        deal_cycle_line: data[:kpi_deal_cycle] ? "• Цикл сделки: #{data[:kpi_deal_cycle]} дн.\n" : ''
      ),
      parse_mode: 'Markdown'
    )
  end

  # ============================================================
  # ПРОФИЛЬ
  # ============================================================

  def handle_profile
    partner = find_partner
    return send_auth_required unless partner

    kpi = partner.current_kpi
    send_message(
      bot_t(
        'profile.title',
        company_name: partner.company_name,
        level_emoji: level_emoji(partner.level),
        level: partner.level,
        rating: partner.rating,
        chips: partner.chips_count,
        verified: partner.verified ? bot_t('profile.verified_yes') : bot_t('profile.verified_no'),
        niches: partner.niches.any? ? bot_t('profile.niches', value: partner.niches.pluck(:name).join(', ')) : '',
        geo: partner.locations.any? ? bot_t('profile.geo', value: partner.locations.pluck(:name).join(', ')) : '',
        kpi: kpi ? bot_t(
          'profile.kpi',
          average_check: number_to_currency(kpi.average_check),
          nps: kpi.nps_score,
          deal_cycle: "#{kpi.deal_cycle_days} дн.",
          monthly_clients: kpi.monthly_clients
        ) : '',
        total_collaborations: partner.total_collaborations_count,
        completed_collaborations: partner.completed_collaborations_count
      ),
      parse_mode: 'Markdown'
    )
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
        bot_t(
          'quest.active',
          title: active_quest.quest.title,
          remaining: "#{remaining / 60} мин #{remaining % 60} сек",
          instructions: active_quest.quest.instructions
        ),
        parse_mode: 'Markdown',
        reply_markup: quest_action_keyboard(active_quest)
      )
      return
    end

    # Предлагаем выбрать тип квеста
    send_message(
      bot_t('quest.choose_type'),
      parse_mode: 'Markdown',
      reply_markup: {
        inline_keyboard: [
          [{ text: bot_t('quest.types.collab'), callback_data: 'quest_type_collaboration' }],
          [{ text: bot_t('quest.types.networking'), callback_data: 'quest_type_networking' }],
          [{ text: bot_t('quest.types.unconventional'), callback_data: 'quest_type_unconventional' }],
          [{ text: bot_t('quest.types.random'), callback_data: 'quest_type_random' }]
        ]
      }
    )
  end

  def generate_quest_for_type(quest_type)
    partner = find_partner
    return send_auth_required unless partner

    result = QuestGeneratorService.call(partner, quest_type: quest_type)

    if result[:error]
      send_message(bot_t('quest.failed', error: result[:error]))
      return
    end

    pq = result[:partner_quest]
    assignment = result[:assignment]
    text = bot_t(
      'quest.new',
      title: pq.quest.title,
      difficulty: difficulty_emoji(pq.quest.difficulty),
      reward: pq.quest.reward_chips,
      time: pq.quest.time_limit_minutes,
      instructions: "#{assignment[:instructions]}\n\n",
      card: assignment[:card] ? bot_t('quest.card', name: assignment[:card][:name], niche: assignment[:card][:niche]) : '',
      partner: assignment[:partner] ? bot_t('quest.partner', company_name: assignment[:partner][:company_name], telegram_username: assignment[:partner][:telegram_username]) : '',
      conversation: assignment[:conversation_starters]&.any? ? bot_t('quest.conversation', items: assignment[:conversation_starters].each_with_index.map { |starter, i| "#{i + 1}. #{starter}" }.join("\n")) : '',
      hypotheses: assignment[:hypotheses_template] ? bot_t('quest.hypotheses', items: assignment[:hypotheses_template].each_with_index.map { |h, i| "#{i + 1}. *#{h[:title]}*: #{h[:hint]}" }.join("\n")) : '',
      reward_note: assignment[:reward_type] == 'contacts' ? bot_t('quest.reward_note', reward_description: assignment[:reward_description]) : ''
    )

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
      send_message(bot_t('find.empty'))
      return
    end

    text = bot_t('find.title') + "\n\n"

    result[:matches].each_with_index do |match, index|
      p = match[:partner]
      text += bot_t('find.match_line', index: index + 1, company_name: p.company_name, level: p.level, rating: p.rating, compatibility: (match[:total_score] * 100).round, roi: match[:roi][:value].round)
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
      send_message(bot_t('game.empty'), reply_markup: { inline_keyboard: [[{ text: bot_t('game.platform_button'), web_app: { url: TelegramMiniAppUrl.call } }]] })
      return
    end

    text = bot_t('game.title') + "\n\n"

    games.each do |game|
      text += bot_t('game.line', name: game.name || 'Игра', join_code: game.join_code, participants: game.game_participants.count, max_participants: game.max_participants)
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
      send_message(bot_t('collab.empty'))
      return
    end

    text = bot_t('collab.title') + "\n\n"

    collabs.each do |collab|
      other = collab.initiator_id == partner.id ? collab.target : collab.initiator
      text += bot_t('collab.line', title: collab.title.truncate(30), company_name: other&.company_name || bot_t('collab.unknown'), status_emoji: status_emoji(collab.status), status: collab.status, roi: collab.estimated_roi&.round || '?')
    end

    send_message(text, parse_mode: 'Markdown')
  end

  # ============================================================
  # СПРАВКА
  # ============================================================

  def handle_help
    text = bot_t('help.text')

    send_message(text, parse_mode: 'Markdown')
  end

  def handle_unknown
    send_message(bot_t('help.unknown_command'))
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
      send_message(bot_t('callback.complete_quest'))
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
      bot_t('verify.budget', niche_name: niche.name),
      parse_mode: 'Markdown',
      reply_markup: {
          inline_keyboard: [
          [
            { text: bot_t('verify.budget_10000'), callback_data: 'verify_budget_10000' },
            { text: bot_t('verify.budget_50000'), callback_data: 'verify_budget_50000' }
          ],
          [
            { text: bot_t('verify.budget_200000'), callback_data: 'verify_budget_200000' },
            { text: bot_t('verify.budget_500000'), callback_data: 'verify_budget_500000' }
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

    send_message(bot_t('verify.geo'), parse_mode: 'Markdown')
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
    send_message(bot_t('auth_required'))
  end

  def bot_t(key, **vars)
    I18n.t("telegram_bot.#{key}", **vars)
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
        [{ text: bot_t('buttons.complete_quest'), callback_data: "complete_quest_#{partner_quest.id}" }]
      ]
    }
  end

  def find_keyboard(matches)
    buttons = matches.first(3).map do |match|
      [{ text: bot_t('buttons.open_partner', name: match[:partner].company_name.truncate(20)), callback_data: "view_partner_#{match[:partner].id}" }]
    end
    { inline_keyboard: buttons }
  end

  def game_keyboard(games)
    buttons = games.map do |game|
      [{ text: bot_t('buttons.open_game', join_code: game.join_code), web_app: { url: TelegramMiniAppUrl.call(join_code: game.join_code) } }]
    end
    { inline_keyboard: buttons }
  end

  # Game & partner actions
  def join_game(game_id)
    partner = find_partner
    return send_auth_required unless partner

    game = GameSession.find_by(id: game_id)
    unless game
      send_message(bot_t('errors.game_not_found'))
      return
    end

    if game.add_participant(partner)
      send_message(bot_t('errors.joined_game', join_code: game.join_code))
    else
      send_message(bot_t('errors.join_failed'))
    end
  end

  def view_partner(partner_id)
    partner = find_partner
    return send_auth_required unless partner

    target = Partner.find_by(id: partner_id)
    unless target
      send_message(bot_t('errors.partner_not_found'))
      return
    end

    compatibility = CompatibilityCalculatorService.call(partner, target)

    text = "👤 *#{target.company_name}*\n\n" \
           "📍 Уровень: #{level_emoji(target.level)} #{target.level}\n" \
           "⭐ Рейтинг: #{target.rating}/5\n" \
           "✅ Верификация: #{target.verified ? bot_t('profile.verified_yes') : bot_t('profile.verified_no')}\n\n" \
           "🎯 *Совместимость: #{compatibility[:percentage].round}%*\n" \
           "• Ниши: #{(compatibility[:details][:niche_match] * 100).round}%\n" \
           "• География: #{(compatibility[:details][:geo_match] * 100).round}%\n" \
           "• KPI: #{(compatibility[:details][:kpi_match] * 100).round}%\n" \
           "• Услуги: #{(compatibility[:details][:service_complementarity] * 100).round}%\n\n" \
           "💡 #{compatibility[:recommendation][:message]}"

    send_message(text, parse_mode: 'Markdown')
  end
end
