# frozen_string_literal: true

module Web
  class GamesController < BaseController
    before_action :require_web_partner!, only: %i[create join assistant_hint vote propose_final sign_agreement kick ban force_advance]
    before_action :set_game_session, only: %i[show state assistant_hint vote propose_final sign_agreement kick ban force_advance]
    before_action :require_web_moderator!, only: %i[kick ban force_advance]

    def index
      render inertia: {
        current_partner: current_web_partner_payload,
        mini_app: params[:mini_app].present?,
        initial_join_code: params[:join_code].to_s.strip.upcase.presence,
        room_options: room_options,
        joinable_sessions: joinable_sessions.map { |session| session_card_payload(session) },
        recent_sessions: recent_sessions.map { |session| session_card_payload(session) }
      }
    end

    def show
      render inertia: room_payload(@game_session)
    end

    def state
      render json: room_payload(@game_session)
    end

    def assistant_hint
      participant = @game_session.game_participants.find_by(partner: current_web_partner)
      return render json: { error: 'Вы не участвуете в этой комнате' }, status: :forbidden unless participant

      card = Card.find_by(id: participant.drawn_card_ids.last)
      assistant = LlmIdeationService.call(current_web_partner, quest_type: :game_room, card: card)
      llm_assisted = assistant.present?
      fallback_reason = llm_assisted ? nil : assistant_fallback_reason(card)

      Rails.logger.info(
        {
          event: 'game.assistant_hint',
          game_session_id: @game_session.id,
          partner_id: current_web_partner.id,
          llm_assisted: llm_assisted,
          fallback_reason: fallback_reason,
          card_id: card&.id
        }.to_json
      )

      render json: {
        llm_assisted: llm_assisted,
        source: llm_assisted ? 'llm' : 'fallback',
        fallback_reason: fallback_reason,
        hint: assistant[:collaboration_hint].presence || deterministic_room_hint(card),
        moderator_hints: assistant[:moderator_hints] || []
      }
    end

    def create
      session = GameSession.new(game_session_params)
      session.moderator = current_web_partner

      if session.save
        session.add_participant(current_web_partner)
        GameRoomBroadcaster.call(session, event: 'room_created', message: 'Комната создана')
        redirect_to game_path(session, partner_id: current_web_partner.id), notice: 'Комната создана'
      else
        redirect_to games_path, alert: session.errors.full_messages.to_sentence
      end
    end

    def join
      session = GameSession.find_by(join_code: join_params[:join_code].to_s.strip.upcase)

      unless session
        redirect_to games_path, alert: 'Комната с таким кодом не найдена'
        return
      end

      participant = session.add_participant(current_web_partner)

      if participant
        GameRoomBroadcaster.call(session, event: 'participant_joined', message: "#{current_web_partner.company_name} присоединился к комнате")
        redirect_to game_path(session, partner_id: current_web_partner.id), notice: 'Вы присоединились к комнате'
      else
        redirect_to games_path, alert: 'Не удалось присоединиться к комнате'
      end
    end

    def vote
      engine = GameEngineService.new(@game_session, current_web_partner)

      begin
        result = engine.vote!(collaboration_id: params[:collaboration_id])

        GameRoomBroadcaster.call(
          @game_session,
          event: 'vote_cast',
          message: "#{current_web_partner.company_name} проголосовал",
          meta: {
            collaboration_id: params[:collaboration_id],
            vote_id: result[:vote].id
          }
        )

        if result[:round_transition]
          transition_event = result[:round_transition][:status] == :final_round ? 'final_round_started' : 'round_completed'
          GameRoomBroadcaster.call(
            @game_session,
            event: transition_event,
            message: result[:round_transition][:message] || 'Раунд завершён',
            meta: result[:round_transition]
          )
        end

        redirect_to game_path(@game_session, partner_id: current_web_partner.id), notice: 'Голос учтён'
      rescue GameEngineService::GameError => e
        redirect_to game_path(@game_session, partner_id: current_web_partner.id), alert: e.message
      end
    end

    def propose_final
      engine = GameEngineService.new(@game_session, current_web_partner)

      begin
        result = engine.propose_final_collaboration!(
          target_partner_id: params[:target_partner_id],
          title: params[:title],
          description: params[:description],
          hypotheses: params[:hypotheses] || []
        )

        GameRoomBroadcaster.call(
          @game_session,
          event: 'final_collaboration_proposed',
          message: 'Финальная коллаборация предложена',
          meta: {
            collaboration_id: result[:collaboration].id,
            target_partner_id: params[:target_partner_id],
            estimated_roi: result[:collaboration].estimated_roi
          }
        )

        redirect_to game_path(@game_session, partner_id: current_web_partner.id), notice: 'Финальная коллаборация предложена'
      rescue GameEngineService::GameError => e
        redirect_to game_path(@game_session, partner_id: current_web_partner.id), alert: e.message
      end
    end

    def sign_agreement
      engine = GameEngineService.new(@game_session, current_web_partner)

      begin
        result = engine.sign_agreement!(
          collaboration_id: params[:collaboration_id],
          agreement_text: params[:agreement_text]
        )

        GameRoomBroadcaster.call(
          @game_session,
          event: result[:fully_signed] ? 'agreement_signed' : 'agreement_confirmation_recorded',
          message: result[:fully_signed] ? 'Договорённость подписана обеими сторонами' : 'Подтверждение договорённости сохранено',
          meta: {
            collaboration_id: result[:collaboration].id,
            bonus_chips: result[:bonus_chips],
            fully_signed: result[:fully_signed]
          }
        )

        notice = result[:fully_signed] ? 'Договорённость подписана обеими сторонами' : 'Подтверждение сохранено. Ждём вторую сторону.'
        redirect_to game_path(@game_session, partner_id: current_web_partner.id), notice: notice
      rescue GameEngineService::GameError => e
        redirect_to game_path(@game_session, partner_id: current_web_partner.id), alert: e.message
      end
    end

    def kick
      partner = Partner.find(params[:target_partner_id])

      if @game_session.kick_participant!(partner)
        GameRoomBroadcaster.call(
          @game_session,
          event: 'participant_kicked',
          message: "#{partner.company_name} удалён из комнаты",
          meta: { partner_id: partner.id }
        )
        redirect_to game_path(@game_session, partner_id: current_web_partner.id), notice: 'Участник удалён'
      else
        redirect_to game_path(@game_session, partner_id: current_web_partner.id), alert: 'Не удалось удалить участника'
      end
    rescue ActiveRecord::RecordNotFound
      redirect_to game_path(@game_session, partner_id: current_web_partner.id), alert: 'Партнёр не найден'
    end

    def ban
      partner = Partner.find(params[:target_partner_id])

      if @game_session.ban_partner!(partner)
        GameRoomBroadcaster.call(
          @game_session,
          event: 'participant_banned',
          message: "#{partner.company_name} заблокирован для этой комнаты",
          meta: { partner_id: partner.id }
        )
        redirect_to game_path(@game_session, partner_id: current_web_partner.id), notice: 'Партнёр заблокирован'
      else
        redirect_to game_path(@game_session, partner_id: current_web_partner.id), alert: 'Не удалось заблокировать партнёра'
      end
    rescue ActiveRecord::RecordNotFound
      redirect_to game_path(@game_session, partner_id: current_web_partner.id), alert: 'Партнёр не найден'
    end

    def force_advance
      result = @game_session.force_advance!
      GameRoomBroadcaster.call(
        @game_session,
        event: result[:status].to_s,
        message: result[:status] == :round_advanced ? 'Раунд принудительно завершён' : 'Ход принудительно сдвинут',
        meta: result
      )
      redirect_to game_path(@game_session, partner_id: current_web_partner.id), notice: 'Переход выполнен'
    rescue ArgumentError, ActiveRecord::RecordInvalid => e
      redirect_to game_path(@game_session, partner_id: current_web_partner.id), alert: e.message
    end

    private

    def set_game_session
      @game_session = GameSession.includes(:moderator, game_participants: :partner, collaborations: %i[initiator target])
                                 .find(params[:id])
    end

    def recent_sessions
      GameSession.includes(:moderator, :game_participants).order(created_at: :desc).limit(8)
    end

    def joinable_sessions
      GameSession.joinable.includes(:moderator, :game_participants).order(created_at: :desc).limit(8)
    end

    def game_session_params
      params.fetch(:game_session, {}).permit(:name, :max_rounds, :max_participants)
    end

    def join_params
      params.fetch(:join, {}).permit(:join_code)
    end

    def room_options
      {
        max_rounds: [5, 8, 10],
        max_participants: [2, 4, 6]
      }
    end

    def session_summary(session)
      {
        id: session.id,
        name: session.name,
        status: session.status,
        join_code: session.join_code,
        participants_count: session.game_participants.count,
        max_participants: session.max_participants,
        current_round: session.current_round,
        max_rounds: session.max_rounds,
        started_at: session.started_at,
        finished_at: session.finished_at,
        moderator: session.moderator && {
          id: session.moderator.id,
          company_name: session.moderator.company_name
        }
      }
    end

    def session_card_payload(session)
      {
        **session_summary(session),
        participants: session.game_participants.includes(:partner).map { |p| participant_payload(p) }
      }
    end

    def room_payload(session)
      {
        room: GameRoomSnapshot.call(session),
        current_partner: current_web_partner_payload,
        mini_app: params[:mini_app].present?,
        can_join: session.status_waiting? && current_web_partner.present? && !session.partners.exists?(id: current_web_partner.id),
        can_start: session.moderator_id == current_web_partner&.id && session.game_participants.count >= 2,
        actions: {
          join_path: join_games_path,
          create_path: games_path,
          state_path: state_game_path(session),
          assistant_hint_path: assistant_hint_game_path(session),
          vote_path: vote_game_path(session),
          propose_final_path: propose_final_game_path(session),
          sign_agreement_path: sign_agreement_game_path(session),
          kick_path: kick_game_path(session),
          ban_path: ban_game_path(session),
          force_advance_path: force_advance_game_path(session)
        }
      }
    end

    def participant_payload(participant)
      {
        id: participant.id,
        partner: {
          id: participant.partner.id,
          company_name: participant.partner.company_name
        },
        position: participant.position,
        level: participant.current_level,
        chips: participant.chips,
        turn_order: participant.turn_order,
        is_current_turn: participant.is_current_turn
      }
    end

    def collaboration_payload(collaboration)
      {
        id: collaboration.id,
        title: collaboration.title,
        description: collaboration.description,
        initiator: collaboration.initiator && {
          id: collaboration.initiator.id,
          company_name: collaboration.initiator.company_name
        },
        target: collaboration.target && {
          id: collaboration.target.id,
          company_name: collaboration.target.company_name
        },
        votes_count: collaboration.votes_count,
        estimated_roi: collaboration.estimated_roi
      }
    end

    def deterministic_room_hint(card)
      own_niche = current_web_partner.primary_niche&.name || 'вашу нишу'
      target = card&.name || 'бизнес из карточки'

      "Соедините #{own_niche} и #{target}: выберите общую аудиторию, короткий пилот и измеримую метрику."
    end

    def assistant_fallback_reason(card)
      return 'llm_consent_missing' if current_web_partner.llm_consent_at.blank?

      provider = Llm::OpenAiCompatibleProvider.new
      return 'llm_provider_disabled' unless provider.enabled?
      return 'card_missing' unless card

      'llm_unavailable'
    end
  end
end
