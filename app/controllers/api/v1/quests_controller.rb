# frozen_string_literal: true

module Api
  module V1
    # Контроллер для работы с квестами
    class QuestsController < BaseController
      before_action :set_quest, only: %i[show start complete]

      # GET /api/v1/quests
      def index
        quests = Quest.active
        quests = quests.by_type(params[:type]) if params[:type].present?
        quests = quests.by_difficulty(params[:difficulty]) if params[:difficulty].present?

        render json: {
          data: quests.map { |q| quest_json(q) },
          active_quests: current_partner_active_quests
        }
      end

      # GET /api/v1/quests/:id
      def show
        render json: { data: quest_json(@quest, detailed: true) }
      end

      # POST /api/v1/quests/:id/start
      def start
        existing = current_partner.partner_quests.active.joins(:quest).where(quests: { quest_type: @quest.quest_type }).first

        if existing
          render json: {
            error: 'У вас уже есть активный квест этого типа',
            active_quest: partner_quest_json(existing)
          }, status: :unprocessable_entity
          return
        end

        result = QuestGeneratorService.call(
          current_partner,
          quest_type: @quest.quest_type,
          difficulty: @quest.difficulty
        )

        if result[:error]
          render json: { error: result[:error] }, status: :unprocessable_entity
        else
          render json: {
            data: partner_quest_json(result[:partner_quest]),
            assignment: result[:assignment]
          }, status: :created
        end
      end

      # POST /api/v1/quests/:id/complete
      def complete
        partner_quest = current_partner.partner_quests.active.find_by!(quest: @quest)

        unless valid_completion?(partner_quest)
          render json: { error: completion_error_message(partner_quest) }, status: :unprocessable_entity
          return
        end

        # Сохраняем ответ
        partner_quest.update!(
          response: params[:response],
          hypotheses: params[:hypotheses] || []
        )

        # Завершаем квест (triggers contact delivery for collaboration/unconventional)
        partner_quest.complete!

        # Создаем коллаборацию если есть данные
        collaboration = create_collaboration_from_quest(partner_quest) if params[:collaboration].present?

        # Парсим контакты для ответа
        contacts = parse_reward_contacts(partner_quest)

        render json: {
          data: partner_quest_json(partner_quest),
          chips_earned: partner_quest.chips_earned,
          collaboration: collaboration ? collaboration_summary(collaboration) : nil,
          contacts: contacts,
          reward_message: build_reward_message(partner_quest, contacts)
        }
      end

      private

      def set_quest
        @quest = Quest.find(params[:id])
      end

      def valid_completion?(partner_quest)
        quest = partner_quest.quest

        case quest.quest_type
        when 'collaboration'
          params[:response].present?
        when 'networking'
          params[:response].present?
        when 'unconventional'
          params[:hypotheses].is_a?(Array) && params[:hypotheses].length >= 3
        else
          true
        end
      end

      def completion_error_message(partner_quest)
        case partner_quest.quest.quest_type
        when 'collaboration'
          'Опишите вашу идею коллаборации в поле response'
        when 'networking'
          'Опишите результат общения с партнером в поле response'
        when 'unconventional'
          'Необходимо описать минимум 3 гипотезы синергии в поле hypotheses (массив объектов с title и description)'
        else
          'Неверный формат ответа для данного квеста'
        end
      end

      def create_collaboration_from_quest(partner_quest)
        collab_params = params.require(:collaboration).permit(:title, :description, :target_id)

        collaboration = current_partner.initiated_collaborations.create!(
          title: collab_params[:title],
          description: collab_params[:description],
          target_id: collab_params[:target_id],
          quest: partner_quest.quest,
          card: partner_quest.assigned_card,
          hypotheses: partner_quest.hypotheses,
          status: :draft
        )

        collaboration.calculate_roi! if collaboration.target.present?
        collaboration
      end

      def parse_reward_contacts(partner_quest)
        return [] unless partner_quest.response.present?
        return [] unless partner_quest.should_send_contacts?

        JSON.parse(partner_quest.response, symbolize_names: true)
      rescue JSON::ParserError
        []
      end

      def build_reward_message(partner_quest, contacts)
        case partner_quest.quest.quest_type
        when 'collaboration'
          if contacts.any?
            "Квест выполнен! Вы получили #{partner_quest.chips_earned} фишек и контакты #{contacts.length} партнеров из ниши «#{partner_quest.assigned_card&.niche&.name || partner_quest.assigned_card&.name}»."
          else
            "Квест выполнен! Вы получили #{partner_quest.chips_earned} фишек."
          end
        when 'networking'
          "Квест выполнен! Вы получили #{partner_quest.chips_earned} фишек за нетворкинг."
        when 'unconventional'
          if contacts.any?
            "Квест выполнен! Вы описали #{partner_quest.hypotheses&.length || 0} гипотез синергии, получили #{partner_quest.chips_earned} фишек и контакты #{contacts.length} партнеров."
          else
            "Квест выполнен! Вы описали #{partner_quest.hypotheses&.length || 0} гипотез и получили #{partner_quest.chips_earned} фишек."
          end
        end
      end

      def current_partner_active_quests
        current_partner.partner_quests.active.includes(:quest, :assigned_card, :assigned_partner).map do |pq|
          partner_quest_json(pq)
        end
      end

      def quest_json(quest, detailed: false)
        base = {
          id: quest.id,
          title: quest.title,
          quest_type: quest.quest_type,
          difficulty: quest.difficulty,
          time_limit_minutes: quest.time_limit_minutes,
          reward_chips: quest.reward_chips
        }

        return base unless detailed

        base.merge(
          description: quest.description,
          instructions: quest.instructions,
          target_niche: quest.target_niche&.name
        )
      end

      def partner_quest_json(partner_quest)
        {
          id: partner_quest.id,
          quest: quest_json(partner_quest.quest),
          status: partner_quest.status,
          assigned_card: card_summary(partner_quest.assigned_card),
          assigned_partner: partner_summary(partner_quest.assigned_partner),
          started_at: partner_quest.started_at,
          expires_at: partner_quest.expires_at,
          time_remaining: partner_quest.time_remaining,
          chips_earned: partner_quest.chips_earned,
          hypotheses: partner_quest.hypotheses
        }
      end

      def card_summary(card)
        return nil unless card

        {
          id: card.id,
          name: card.name,
          level: card.level,
          niche: card.niche&.name,
          collaboration_hint: card.collaboration_hint
        }
      end

      def partner_summary(partner)
        return nil unless partner

        {
          id: partner.id,
          company_name: partner.company_name,
          niches: partner.niches.pluck(:name)
        }
      end

      def collaboration_summary(collaboration)
        {
          id: collaboration.id,
          title: collaboration.title,
          status: collaboration.status,
          estimated_roi: collaboration.estimated_roi
        }
      end
    end
  end
end
