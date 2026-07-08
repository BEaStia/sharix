# frozen_string_literal: true

module Api
  module V1
    module Game
      # Контроллер для игровых сессий
      class SessionsController < BaseController
        before_action :set_session, only: %i[show join start roll submit_collaboration vote state
                                           swap_card propose_final sign_agreement]

        # GET /api/v1/game/sessions
        def index
          sessions = GameSession.includes(:moderator, :game_participants)

          sessions = case params[:filter]
                     when 'joinable'
                       sessions.status_waiting
                     when 'active'
                       sessions.status_active.or(sessions.status_voting)
                     when 'my'
                       sessions.joins(:game_participants).where(game_participants: { partner_id: current_partner.id })
                     else
                       sessions
                     end

          sessions = sessions.order(created_at: :desc).limit(20)

          render json: { data: sessions.map { |s| session_json(s) } }
        end

        # GET /api/v1/game/sessions/:id
        def show
          render json: { data: session_json(@session, detailed: true) }
        end

        # POST /api/v1/game/sessions
        def create
          session = GameSession.new(session_params)
          session.moderator = current_partner

          if session.save
            # Модератор автоматически становится участником
            session.add_participant(current_partner)
            GameRoomBroadcaster.call(session, event: 'room_created', message: 'Комната создана')

            render json: { data: session_json(session) }, status: :created
          else
            render json: { errors: session.errors.full_messages }, status: :unprocessable_entity
          end
        end

        # POST /api/v1/game/sessions/:id/join
        def join
          unless @session.status_waiting?
            render json: { error: 'Невозможно присоединиться к этой игре' }, status: :unprocessable_entity
            return
          end

          participant = @session.add_participant(current_partner)

          if participant
            GameRoomBroadcaster.call(@session, event: 'participant_joined', message: "#{current_partner.company_name} присоединился к комнате")
            render json: {
              data: session_json(@session),
              participant: participant_json(participant)
            }
          else
            render json: { error: 'Не удалось присоединиться (возможно, игра заполнена)' }, status: :unprocessable_entity
          end
        end

        # POST /api/v1/game/sessions/:id/start
        def start
          authorize_moderator!

          if @session.may_start_game?
            @session.start_game!
            GameRoomBroadcaster.call(@session, event: 'game_started', message: 'Игра началась!')
            render json: { data: session_json(@session), message: 'Игра началась!' }
          else
            render json: { error: 'Невозможно начать игру (минимум 2 участника)' }, status: :unprocessable_entity
          end
        end

        # POST /api/v1/game/sessions/:id/roll
        def roll
          engine = GameEngineService.new(@session, current_partner)

          begin
            result = engine.roll_dice!
            GameRoomBroadcaster.call(@session, event: 'turn_rolled', message: 'Ход обновлён')
            render json: { data: result }
          rescue GameEngineService::GameError => e
            render json: { error: e.message }, status: :unprocessable_entity
          end
        end

        # POST /api/v1/game/sessions/:id/submit_collaboration
        def submit_collaboration
          engine = GameEngineService.new(@session, current_partner)

          begin
            result = engine.submit_collaboration!(
              title: params[:title],
              description: params[:description],
              hypotheses: params[:hypotheses] || []
            )
            GameRoomBroadcaster.call(@session, event: 'collaboration_submitted', message: 'Коллаборация добавлена')

            render json: {
              data: collaboration_json(result[:collaboration]),
              next_turn: partner_summary(result[:next_turn])
            }
          rescue GameEngineService::GameError => e
            render json: { error: e.message }, status: :unprocessable_entity
          end
        end

        # POST /api/v1/game/sessions/:id/vote
        def vote
          engine = GameEngineService.new(@session, current_partner)

          begin
            result = engine.vote!(collaboration_id: params[:collaboration_id])
            GameRoomBroadcaster.call(
              @session,
              event: 'vote_cast',
              message: 'Голос учтён',
              meta: {
                collaboration_id: params[:collaboration_id],
                vote_id: result[:vote].id
              }
            )

            if result[:round_transition]
              transition_event = result[:round_transition][:status] == :final_round ? 'final_round_started' : 'round_completed'
              GameRoomBroadcaster.call(
                @session,
                event: transition_event,
                message: result[:round_transition][:message] || 'Раунд завершён',
                meta: result[:round_transition]
              )
            end

            render json: {
              data: {
                vote: result[:vote].id,
                round_transition: result[:round_transition]
              },
              message: 'Голос учтен'
            }
          rescue GameEngineService::GameError => e
            render json: { error: e.message }, status: :unprocessable_entity
          end
        end

        # GET /api/v1/game/sessions/:id/state
        def state
          engine = GameEngineService.new(@session, current_partner)
          result = engine.call

          # Добавляем коллаборации текущего раунда
          result[:round_collaborations] = @session.round_collaborations.map { |c| collaboration_json(c) }

          # Если финальный раунд — добавляем подписанные договоренности
          if @session.is_final_round?
            result[:signed_agreements] = @session.signed_agreements.map { |c| agreement_json(c) }
          end

          render json: { data: result }
        end

        # POST /api/v1/game/sessions/:id/swap_card
        def swap_card
          engine = GameEngineService.new(@session, current_partner)

          begin
            result = engine.swap_card!(target_participant_id: params[:target_participant_id])
            GameRoomBroadcaster.call(@session, event: 'card_swapped', message: 'Карточка обменена')
            render json: { data: result }
          rescue GameEngineService::GameError => e
            render json: { error: e.message }, status: :unprocessable_entity
          end
        end

        # POST /api/v1/game/sessions/:id/propose_final
        def propose_final
          engine = GameEngineService.new(@session, current_partner)

          begin
            result = engine.propose_final_collaboration!(
              target_partner_id: params[:target_partner_id],
              title: params[:title],
              description: params[:description],
              hypotheses: params[:hypotheses] || []
            )
            GameRoomBroadcaster.call(@session, event: 'final_collaboration_proposed', message: 'Финальная коллаборация предложена')

            render json: {
              data: collaboration_json(result[:collaboration]),
              estimated_roi: result[:collaboration].estimated_roi
            }
          rescue GameEngineService::GameError => e
            render json: { error: e.message }, status: :unprocessable_entity
          end
        end

        # POST /api/v1/game/sessions/:id/sign_agreement
        def sign_agreement
          engine = GameEngineService.new(@session, current_partner)

          begin
            result = engine.sign_agreement!(
              collaboration_id: params[:collaboration_id],
              agreement_text: params[:agreement_text]
            )
            GameRoomBroadcaster.call(
              @session,
              event: result[:fully_signed] ? 'agreement_signed' : 'agreement_confirmation_recorded',
              message: result[:fully_signed] ? 'Договорённость подписана обеими сторонами' : 'Подтверждение договорённости сохранено'
            )

            render json: {
              data: agreement_json(result[:collaboration]),
              bonus_chips: result[:bonus_chips],
              fully_signed: result[:fully_signed],
              message: result[:fully_signed] ? 'Договоренность подписана!' : 'Подтверждение сохранено'
            }
          rescue GameEngineService::GameError => e
            render json: { error: e.message }, status: :unprocessable_entity
          end
        end

        private

        def set_session
          @session = GameSession.find(params[:id])
        end

        def authorize_moderator!
          return if @session.moderator_id == current_partner.id

          render json: { error: 'Только модератор может выполнить это действие' }, status: :forbidden
        end

        def session_params
          params.require(:game_session).permit(:name, :max_rounds, :max_participants)
        end

        def session_json(session, detailed: false)
          base = {
            id: session.id,
            name: session.name,
            status: session.status,
            join_code: session.join_code,
            current_round: session.current_round,
            max_rounds: session.max_rounds,
            participants_count: session.game_participants.count,
            max_participants: session.max_participants,
            moderator: partner_summary(session.moderator),
            started_at: session.started_at,
            finished_at: session.finished_at
          }

          return base unless detailed

          base.merge(
            participants: session.game_participants.by_turn_order.map { |p| participant_json(p) },
            current_turn: participant_json(session.current_participant),
            started_at: session.started_at,
            finished_at: session.finished_at,
            current_turn_started_at: session.current_turn_started_at
          )
        end

        def participant_json(participant)
          return nil unless participant

          {
            id: participant.id,
            partner: partner_summary(participant.partner),
            position: participant.position,
            level: participant.current_level,
            chips: participant.chips,
            turn_order: participant.turn_order,
            is_current_turn: participant.is_current_turn
          }
        end

        def partner_summary(partner)
          return nil unless partner

          {
            id: partner.id,
            company_name: partner.company_name
          }
        end

        def collaboration_json(collaboration)
          {
            id: collaboration.id,
            title: collaboration.title,
            description: collaboration.description,
            hypotheses: collaboration.hypotheses,
            initiator: partner_summary(collaboration.initiator),
            target: partner_summary(collaboration.target),
            votes_count: collaboration.votes_count,
            estimated_roi: collaboration.estimated_roi,
            agreement_signed: collaboration.agreement_signed,
            agreement_confirmations: collaboration.agreement_confirmations
          }
        end

        def agreement_json(collaboration)
          {
            id: collaboration.id,
            title: collaboration.title,
            description: collaboration.description,
            initiator: partner_summary(collaboration.initiator),
            target: partner_summary(collaboration.target),
            agreement_text: collaboration.agreement_text,
            agreement_signed: collaboration.agreement_signed,
            agreement_confirmations: collaboration.agreement_confirmations,
            agreement_signed_at: collaboration.agreement_signed_at,
            estimated_roi: collaboration.estimated_roi
          }
        end
      end
    end
  end
end
