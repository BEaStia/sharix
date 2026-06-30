# frozen_string_literal: true

module Api
  module V1
    # Контроллер для работы с коллаборациями
    class CollaborationsController < BaseController
      before_action :set_collaboration, only: %i[show update propose accept reject roi]

      # GET /api/v1/collaborations
      def index
        collaborations = current_partner.all_collaborations
                                        .includes(:initiator, :target, :card)
                                        .order(created_at: :desc)

        collaborations = filter_collaborations(collaborations)
        collaborations = collaborations.page(page_params[:page]).per(page_params[:per_page])

        render json: {
          data: collaborations.map { |c| collaboration_json(c) },
          meta: pagination_meta(collaborations)
        }
      end

      # GET /api/v1/collaborations/:id
      def show
        render json: { data: collaboration_json(@collaboration, detailed: true) }
      end

      # POST /api/v1/collaborations
      def create
        collaboration = current_partner.initiated_collaborations.build(collaboration_params)

        if collaboration.save
          # Расчет ROI если указан target
          collaboration.calculate_roi! if collaboration.target.present?

          render json: { data: collaboration_json(collaboration) }, status: :created
        else
          render json: { errors: collaboration.errors.full_messages }, status: :unprocessable_entity
        end
      end

      # PUT /api/v1/collaborations/:id
      def update
        authorize_collaboration!

        if @collaboration.update(collaboration_params)
          render json: { data: collaboration_json(@collaboration) }
        else
          render json: { errors: @collaboration.errors.full_messages }, status: :unprocessable_entity
        end
      end

      # POST /api/v1/collaborations/:id/propose
      def propose
        authorize_initiator!

        if @collaboration.may_propose?
          @collaboration.propose!
          render json: { data: collaboration_json(@collaboration), message: 'Коллаборация предложена' }
        else
          render json: { error: 'Невозможно предложить коллаборацию в текущем статусе' }, status: :unprocessable_entity
        end
      end

      # POST /api/v1/collaborations/:id/accept
      def accept
        authorize_target!

        if @collaboration.may_agree?
          @collaboration.agree!
          render json: { data: collaboration_json(@collaboration), message: 'Коллаборация принята' }
        else
          render json: { error: 'Невозможно принять коллаборацию в текущем статусе' }, status: :unprocessable_entity
        end
      end

      # POST /api/v1/collaborations/:id/reject
      def reject
        authorize_participant!

        if @collaboration.may_reject?
          @collaboration.reject!
          render json: { data: collaboration_json(@collaboration), message: 'Коллаборация отклонена' }
        else
          render json: { error: 'Невозможно отклонить коллаборацию в текущем статусе' }, status: :unprocessable_entity
        end
      end

      # GET /api/v1/collaborations/:id/roi
      def roi
        if @collaboration.target.present?
          result = RoiCalculatorService.call(
            @collaboration.initiator,
            @collaboration.target,
            @collaboration
          )

          # Сохраняем расчет
          @collaboration.update!(
            estimated_roi: result[:roi],
            roi_calculation: result[:details]
          )

          render json: { data: result }
        else
          render json: { error: 'Не указан целевой партнер для расчета ROI' }, status: :unprocessable_entity
        end
      end

      private

      def set_collaboration
        @collaboration = Collaboration.find(params[:id])
      end

      def authorize_collaboration!
        return if @collaboration.participants.include?(current_partner)

        render json: { error: 'Доступ запрещен' }, status: :forbidden
      end

      def authorize_initiator!
        return if @collaboration.initiator_id == current_partner.id

        render json: { error: 'Только инициатор может выполнить это действие' }, status: :forbidden
      end

      def authorize_target!
        return if @collaboration.target_id == current_partner.id

        render json: { error: 'Только получатель может выполнить это действие' }, status: :forbidden
      end

      def authorize_participant!
        authorize_collaboration!
      end

      def collaboration_params
        params.require(:collaboration).permit(
          :title, :description, :target_id, :card_id, :quest_id,
          hypotheses: %i[title description]
        )
      end

      def filter_collaborations(collaborations)
        collaborations = collaborations.where(status: params[:status]) if params[:status].present?
        collaborations = collaborations.where(initiator_id: current_partner.id) if params[:role] == 'initiator'
        collaborations = collaborations.where(target_id: current_partner.id) if params[:role] == 'target'
        collaborations
      end

      def collaboration_json(collaboration, detailed: false)
        base = {
          id: collaboration.id,
          title: collaboration.title,
          status: collaboration.status,
          initiator: partner_summary(collaboration.initiator),
          target: partner_summary(collaboration.target),
          estimated_roi: collaboration.estimated_roi,
          created_at: collaboration.created_at
        }

        return base unless detailed

        base.merge(
          description: collaboration.description,
          hypotheses: collaboration.hypotheses,
          card: card_json(collaboration.card),
          quest_id: collaboration.quest_id,
          roi_calculation: collaboration.roi_calculation,
          agreed_at: collaboration.agreed_at,
          completed_at: collaboration.completed_at,
          votes_count: collaboration.votes_count
        )
      end

      def partner_summary(partner)
        return nil unless partner

        {
          id: partner.id,
          company_name: partner.company_name,
          level: partner.level
        }
      end

      def card_json(card)
        return nil unless card

        {
          id: card.id,
          name: card.name,
          level: card.level
        }
      end
    end
  end
end
