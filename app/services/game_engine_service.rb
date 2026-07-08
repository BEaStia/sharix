# frozen_string_literal: true

# Сервис игровой механики
#
# Управляет ходом игры, бросками кубика, выдачей карточек,
# специальными событиями и подсчетом очков
#
# Механика:
# - Поле из 40 клеток, 4 уровня по 10 клеток
# - Игрок бросает кубик, двигается, вытягивает карточку
# - 5 минут на придумывание коллаборации
# - После каждого круга — голосование (1 фишка лучшему)
# - Бонус 1 фишка от модератора за переход на новый уровень
# - Спец. клетки с особыми заданиями
# - Финальный круг: игроки предлагают коллаборации друг другу
#
class GameEngineService < ApplicationService
  class GameError < StandardError; end

  # Специальные клетки на поле
  SPECIAL_CELLS = {
    3 => :swap_card,          # Обмен карточками с другим игроком
    5 => :neighbor_left,      # Коллаборация с соседом слева
    8 => :double_chips,       # Удвоение фишек за этот ход
    12 => :extra_turn,        # Дополнительный ход
    15 => :neighbor_right,    # Коллаборация с соседом справа
    18 => :challenge,         # Быстрый вызов (2 минуты)
    22 => :team_collab,       # Командная коллаборация с соседями
    25 => :moderator_choice,  # Модератор выбирает партнера
    28 => :wildcard,          # Джокер — любая карточка любого уровня
    33 => :swap_card,         # Обмен карточками
    35 => :free_choice,       # Свободный выбор партнера
    38 => :double_chips       # Удвоение фишек
  }.freeze

  # Лимит времени по типу события (в секундах)
  TIME_LIMITS = {
    default: 5.minutes.to_i,
    challenge: 2.minutes.to_i,
    team_collab: 7.minutes.to_i
  }.freeze

  def initialize(game_session, current_partner = nil)
    @game_session = game_session
    @current_partner = current_partner
  end

  def call
    {
      session: session_state,
      participants: participants_state,
      current_turn: current_turn_state,
      leaderboard: leaderboard,
      special_cells: SPECIAL_CELLS
    }
  end

  # Бросок кубика
  def roll_dice!
    validate_can_roll!

    participant = @game_session.current_participant
    result = participant.roll_dice!

    card = handle_position(participant, result[:new_position])
    special_event = SPECIAL_CELLS[result[:new_position]]

    # Обработка спец-эффектов
    handle_special_effects(participant, special_event)

    time_limit = case special_event
                 when :challenge then TIME_LIMITS[:challenge]
                 when :team_collab then TIME_LIMITS[:team_collab]
                 else TIME_LIMITS[:default]
                 end

    {
      dice: result[:dice],
      new_position: result[:new_position],
      level: participant.current_level,
      level_up: result[:level_up],
      card: card_response(card),
      special_event: special_event,
      special_description: special_event ? Card.new(special_type: special_event.to_s).special_description : nil,
      time_limit: time_limit,
      has_extra_turn: participant.has_extra_turn?
    }
  end

  # Подача коллаборации
  def submit_collaboration!(title:, description:, hypotheses: [], card_id: nil)
    participant = @game_session.current_participant
    validate_participant!(participant)

    collaboration = @game_session.collaborations.create!(
      initiator: participant.partner,
      card_id: card_id,
      title: title,
      description: description,
      hypotheses: hypotheses,
      round: @game_session.current_round,
      status: :proposed
    )

    # Удвоение фишек при спец-клетке double_chips
    special = SPECIAL_CELLS[participant.position]
    if special == :double_chips
      participant.add_chips!(1) # +1 бонусная фишка (помимо возможных от голосования)
    end

    # Переход хода (или использование доп. хода)
    if participant.has_extra_turn?
      participant.use_extra_turn!
      # Остаётся ход текущего игрока
    else
      @game_session.advance_turn
    end

    {
      collaboration: collaboration,
      next_turn: @game_session.current_participant&.partner,
      bonus_chips: special == :double_chips
    }
  end

  # Обмен карточками между игроками
  def swap_card!(target_participant_id:)
    participant = @game_session.current_participant
    validate_participant!(participant)

    target = @game_session.game_participants.find(target_participant_id)

    # Обмениваем последние вытянутые карточки
    my_cards = participant.drawn_card_ids || []
    their_cards = target.drawn_card_ids || []

    return { error: 'Нет карточек для обмена' } if my_cards.empty? || their_cards.empty?

    my_last = my_cards.last
    their_last = their_cards.last

    participant.update!(drawn_card_ids: my_cards[0..-2] + [their_last])
    target.update!(drawn_card_ids: their_cards[0..-2] + [my_last])

    {
      swapped: true,
      your_new_card: Card.find_by(id: their_last),
      their_new_card: Card.find_by(id: my_last)
    }
  end

  # Голосование
  def vote!(collaboration_id:)
    vote = nil
    round_transition = nil

    @game_session.with_lock do
      validate_can_vote!

      collaboration = @game_session.collaborations.find(collaboration_id)
      raise GameError, 'Нельзя голосовать за свою коллаборацию' if collaboration.initiator_id == @current_partner.id

      vote = @game_session.votes.create(
        voter: @current_partner,
        collaboration: collaboration,
        round: @game_session.current_round
      )
      raise GameError, vote.errors.full_messages.to_sentence unless vote.persisted?

      # Проверяем, все ли проголосовали
      round_transition = check_voting_complete
    end

    { vote: vote, round_transition: round_transition }
  end

  # Переход к следующему раунду
  def next_round!
    raise GameError, 'Игра не в режиме голосования' unless @game_session.status_voting?

    # Определяем победителя раунда
    winner = @game_session.round_winner

    if @game_session.current_round >= @game_session.max_rounds
      start_final_round!
      return { status: :final_round, message: 'Начинается финальный раунд!' }
    end

    @game_session.next_round!

    {
      status: :next_round,
      round: @game_session.current_round,
      round_winner: winner ? { title: winner.title, initiator: winner.initiator.company_name } : nil,
      current_turn: @game_session.current_participant&.partner
    }
  end

  # Начало финального раунда
  def start_final_round!
    @game_session.update!(is_final_round: true, final_round_started_at: Time.current)
    @game_session.finish_game!
  end

  # Финальный раунд - предложение коллабораций друг другу
  def propose_final_collaboration!(target_partner_id:, title:, description:, hypotheses: [])
    raise GameError, 'Не финальный раунд' unless @game_session.is_final_round?
    raise GameError, 'Вы не участник этой комнаты' unless @game_session.partners.exists?(id: @current_partner.id)

    target = @game_session.partners.find_by(id: target_partner_id)
    raise GameError, 'Партнёр не участвует в этой комнате' unless target
    raise GameError, 'Нельзя предложить финальную коллаборацию самому себе' if target.id == @current_partner.id

    collaboration = Collaboration.create!(
      initiator: @current_partner,
      target: target,
      game_session: @game_session,
      round: @game_session.current_round,
      title: title,
      description: description,
      hypotheses: hypotheses,
      status: :proposed
    )

    # Расчет ROI
    collaboration.calculate_roi!

    { collaboration: collaboration }
  end

  # Подписание договоренности в финальном раунде
  def sign_agreement!(collaboration_id:, agreement_text:)
    raise GameError, 'Не финальный раунд' unless @game_session.is_final_round?

    result = nil

    Collaboration.transaction do
      collaboration = @game_session.collaborations.lock.find(collaboration_id)

      unless collaboration.participants.include?(@current_partner)
        raise GameError, 'Вы не участник этой коллаборации'
      end

      if collaboration.agreement_signed?
        result = {
          collaboration: collaboration,
          bonus_chips: 0,
          fully_signed: true
        }
        next
      end

      collaboration.record_agreement_confirmation!(@current_partner, text: agreement_text)
      fully_signed = collaboration.reload.agreement_fully_confirmed?

      unless fully_signed
        result = {
          collaboration: collaboration,
          bonus_chips: 0,
          fully_signed: false
        }
        next
      end

      collaboration.update!(
        agreement_signed: true,
        agreement_signed_at: Time.current
      )

      # Обе стороны получают бонусные фишки за подписание
      collaboration.participants.each do |partner|
        partner.add_chips!(2)
        participant = @game_session.game_participants.find_by(partner: partner)
        participant&.add_chips!(2)
      end

      result = { collaboration: collaboration.reload, bonus_chips: 2, fully_signed: true }
    end

    result
  rescue ActiveRecord::RecordNotFound
    raise GameError, 'Коллаборация не найдена в этой комнате'
  end

  private

  def validate_can_roll!
    raise GameError, 'Игра не активна' unless @game_session.status_active?

    participant = @game_session.current_participant
    raise GameError, 'Не ваш ход' unless participant&.partner_id == @current_partner&.id
    validate_turn_time!(participant)
  end

  def validate_participant!(participant)
    raise GameError, 'Не ваш ход' unless participant&.partner_id == @current_partner&.id
    validate_turn_time!(participant)
  end

  def validate_can_vote!
    raise GameError, 'Сейчас не время голосования' unless @game_session.status_voting?
    raise GameError, 'Вы не участник игры' unless @game_session.partners.include?(@current_partner)

    existing_vote = @game_session.votes.find_by(voter: @current_partner, round: @game_session.current_round)
    raise GameError, 'Вы уже голосовали в этом раунде' if existing_vote
  end

  def handle_position(participant, position)
    special_event = SPECIAL_CELLS[position]

    if special_event
      handle_special_event(participant, special_event)
    else
      participant.draw_card
    end
  end

  def handle_special_event(participant, event_type)
    case event_type
    when :neighbor_left
      neighbor = find_neighbor(participant, :left)
      Card.new(
        name: "Коллаборация с #{neighbor&.partner&.company_name || 'соседом слева'}",
        special: true,
        special_type: 'neighbor_left'
      )
    when :neighbor_right
      neighbor = find_neighbor(participant, :right)
      Card.new(
        name: "Коллаборация с #{neighbor&.partner&.company_name || 'соседом справа'}",
        special: true,
        special_type: 'neighbor_right'
      )
    when :moderator_choice
      Card.new(
        name: 'Выбор модератора',
        special: true,
        special_type: 'moderator_choice',
        description: 'Модератор выбирает партнера для коллаборации'
      )
    when :free_choice
      Card.new(
        name: 'Свободный выбор',
        special: true,
        special_type: 'free_choice',
        description: 'Выберите любого партнера для коллаборации'
      )
    when :swap_card
      Card.new(
        name: 'Обмен карточками',
        special: true,
        special_type: 'swap_card',
        description: 'Обменяйтесь карточками с любым другим игроком'
      )
    when :double_chips
      # Вытягиваем обычную карточку, но с удвоением фишек
      card = participant.draw_card
      card || Card.new(
        name: 'Удвоение фишек',
        special: true,
        special_type: 'double_chips',
        description: 'Удвоение фишек за этот ход'
      )
    when :extra_turn
      # Вытягиваем обычную карточку + получаем доп. ход
      card = participant.draw_card
      card || Card.new(
        name: 'Дополнительный ход',
        special: true,
        special_type: 'extra_turn',
        description: 'Вы получаете дополнительный ход'
      )
    when :challenge
      # Обычная карточка, но только 2 минуты
      participant.draw_card
    when :team_collab
      left = find_neighbor(participant, :left)
      right = find_neighbor(participant, :right)
      names = [left, right].compact.map { |n| n.partner.company_name }.join(' и ')
      Card.new(
        name: "Командная коллаборация с #{names}",
        special: true,
        special_type: 'team_collab',
        description: "Объединитесь с соседями (#{names}) для общей идеи коллаборации"
      )
    when :wildcard
      # Джокер — игрок выбирает карточку любого уровня
      Card.new(
        name: 'Джокер',
        special: true,
        special_type: 'wildcard',
        description: 'Выберите карточку любого уровня для коллаборации'
      )
    end
  end

  # Обработка спец-эффектов (автоматические бонусы)
  def handle_special_effects(participant, special_event)
    case special_event
    when :extra_turn
      participant.grant_extra_turn!
    when :double_chips
      # Обрабатывается при submit_collaboration
    end
  end

  def find_neighbor(participant, direction)
    participants = @game_session.game_participants.by_turn_order.to_a
    current_index = participants.index(participant)

    neighbor_index = case direction
                     when :left
                       (current_index - 1) % participants.count
                     when :right
                       (current_index + 1) % participants.count
                     end

    participants[neighbor_index]
  end

  def check_voting_complete
    total_participants = @game_session.game_participants.count
    votes_in_round = @game_session.votes.for_round(@game_session.current_round).count

    return nil if votes_in_round < total_participants

    next_round!
  end

  def determine_game_winner
    @game_session.game_participants.by_chips.first
  end

  def card_response(card)
    return nil unless card

    {
      id: card.id,
      name: card.name,
      description: card.description,
      level: card.level,
      special: card.special,
      special_type: card.special_type,
      special_description: card.special_description,
      niche: card.niche&.name,
      collaboration_hint: card.collaboration_hint,
      partner_example: card.partner_example
    }
  end

  def session_state
    {
      id: @game_session.id,
      name: @game_session.name,
      status: @game_session.status,
      current_round: @game_session.current_round,
      max_rounds: @game_session.max_rounds,
      join_code: @game_session.join_code,
      is_final_round: @game_session.is_final_round?,
      current_turn_started_at: @game_session.current_turn_started_at
    }
  end

  def participants_state
    @game_session.game_participants.includes(:partner).map do |p|
      {
        id: p.id,
        partner: {
          id: p.partner.id,
          company_name: p.partner.company_name
        },
        position: p.position,
        level: p.current_level,
        chips: p.chips,
        turn_order: p.turn_order,
        is_current_turn: p.is_current_turn,
        has_extra_turn: p.has_extra_turn?
      }
    end
  end

  def current_turn_state
    participant = @game_session.current_participant
    return nil unless participant

    time_limit_seconds = turn_time_limit_seconds(participant)
    turn_started_at = @game_session.current_turn_started_at || @game_session.started_at || Time.current
    turn_ends_at = turn_started_at + time_limit_seconds
    seconds_left = [(turn_ends_at - Time.current).ceil, 0].max

    {
      partner_id: participant.partner_id,
      company_name: participant.partner.company_name,
      position: participant.position,
      level: participant.current_level,
      has_extra_turn: participant.has_extra_turn?,
      turn_started_at: turn_started_at,
      time_limit_seconds: time_limit_seconds,
      turn_ends_at: turn_ends_at,
      seconds_left: seconds_left,
      expired: seconds_left.zero?
    }
  end

  def leaderboard
    @game_session.game_participants.by_chips.limit(10).map do |p|
      {
        partner_id: p.partner_id,
        company_name: p.partner.company_name,
        chips: p.chips,
        position: p.position,
        level: p.current_level
      }
    end
  end

  def turn_time_limit_seconds(participant)
    special_event = SPECIAL_CELLS[participant.position]

    case special_event
    when :challenge
      TIME_LIMITS[:challenge]
    when :team_collab
      TIME_LIMITS[:team_collab]
    else
      TIME_LIMITS[:default]
    end
  end

  def validate_turn_time!(participant)
    return unless @game_session.current_turn_started_at

    turn_ends_at = @game_session.current_turn_started_at + turn_time_limit_seconds(participant)
    return if Time.current <= turn_ends_at

    raise GameError, 'Время хода истекло'
  end
end
