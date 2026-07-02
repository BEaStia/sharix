# frozen_string_literal: true

module Web
  class GamesController < BaseController
    before_action :require_web_partner!, only: %i[create join]
    before_action :set_game_session, only: %i[show]

    def index
      render inertia: {
        current_partner: current_web_partner_payload,
        room_options: room_options,
        joinable_sessions: joinable_sessions.map { |session| session_card_payload(session) },
        recent_sessions: recent_sessions.map { |session| session_card_payload(session) }
      }
    end

    def show
      render inertia: room_payload(@game_session)
    end

    def create
      session = GameSession.new(game_session_params)
      session.moderator = current_web_partner

      if session.save
        session.add_participant(current_web_partner)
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
        redirect_to game_path(session, partner_id: current_web_partner.id), notice: 'Вы присоединились к комнате'
      else
        redirect_to games_path, alert: 'Не удалось присоединиться к комнате'
      end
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
        max_participants: [4, 6, 8]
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
      engine = GameEngineService.new(session, current_web_partner)
      state = engine.call

      {
        room: {
          **session_summary(session),
          state: state[:session].merge(
            started_at: session.started_at,
            finished_at: session.finished_at
          ),
          participants: state[:participants],
          current_turn: state[:current_turn],
          leaderboard: state[:leaderboard],
          special_cells: state[:special_cells],
          round_collaborations: session.round_collaborations.map { |collaboration| collaboration_payload(collaboration) }
        },
        current_partner: current_web_partner_payload,
        can_join: session.status_waiting? && current_web_partner.present? && !session.partners.exists?(id: current_web_partner.id),
        can_start: session.moderator_id == current_web_partner&.id && session.game_participants.count >= 2,
        actions: {
          join_path: join_games_path,
          create_path: games_path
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
  end
end
