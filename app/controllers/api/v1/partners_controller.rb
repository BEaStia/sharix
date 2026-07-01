# frozen_string_literal: true

module Api
  module V1
    # Контроллер для работы с партнерами
    class PartnersController < BaseController
      skip_before_action :authenticate_partner!, only: %i[create]

      before_action :set_partner, only: %i[show update destroy matches kpis]

      # GET /api/v1/partners
      def index
        partners = Partner.verified.active
        partners = apply_filters(partners)
        partners = partners.page(page_params[:page]).per(page_params[:per_page])

        render json: {
          data: partners.map { |p| partner_json(p) },
          meta: pagination_meta(partners)
        }
      end

      # GET /api/v1/partners/search
      def search
        result = PartnerMatcherService.call(
          current_partner,
          limit: params[:limit] || 20,
          filters: search_filters
        )

        render json: {
          data: result[:matches].map { |m| match_json(m) },
          meta: {
            total_candidates: result[:total_candidates],
            filters_applied: result[:filters_applied]
          }
        }
      end

      # GET /api/v1/partners/:id
      def show
        render json: { data: partner_json(@partner, detailed: true) }
      end

      # POST /api/v1/partners
      def create
        partner = Partner.new(partner_params)

        if partner.save
          token = generate_jwt_token(partner)
          render json: {
            data: partner_json(partner),
            token: token
          }, status: :created
        else
          render json: { errors: partner.errors.full_messages }, status: :unprocessable_entity
        end
      end

      # PUT /api/v1/partners/:id
      def update
        return unless authorize_partner!(@partner)

        if @partner.update(partner_params)
          render json: { data: partner_json(@partner) }
        else
          render json: { errors: @partner.errors.full_messages }, status: :unprocessable_entity
        end
      end

      # DELETE /api/v1/partners/:id
      def destroy
        return unless authorize_partner!(@partner)

        @partner.update!(active: false)
        head :no_content
      end

      # GET /api/v1/partners/:id/matches
      def matches
        result = PartnerMatcherService.call(
          @partner,
          limit: params[:limit] || 10,
          filters: search_filters
        )

        render json: {
          data: result[:matches].map { |m| match_json(m) }
        }
      end

      # GET /api/v1/partners/:id/kpis
      def kpis
        kpis = @partner.partner_kpis.recent.limit(12)

        render json: {
          data: kpis.map { |k| kpi_json(k) },
          current: kpi_json(@partner.current_kpi)
        }
      end

      private

      def set_partner
        @partner = Partner.find(params[:id])
      end

      def authorize_partner!(partner)
        return true if partner.id == current_partner.id

        render json: { error: 'Доступ запрещен' }, status: :forbidden
        false
      end

      def partner_params
        params.require(:partner).permit(
          :company_name, :website, :inn, :description,
          :contact_email, :contact_phone, :telegram_id, :telegram_username,
          :partner_type, :collaboration_budget, :level, :password, :password_confirmation,
          niche_ids: [], location_ids: []
        )
      end

      def search_filters
        {
          niche_ids: params[:niche_ids],
          location_ids: params[:location_ids],
          budget_min: params[:budget_min],
          budget_max: params[:budget_max],
          levels: params[:levels]
        }.compact
      end

      def apply_filters(partners)
        partners = partners.in_niches(params[:niche_ids]) if params[:niche_ids].present?
        partners = partners.in_locations(params[:location_ids]) if params[:location_ids].present?
        partners = partners.by_level(params[:level]) if params[:level].present?

        if params[:budget_min] || params[:budget_max]
          min = params[:budget_min] || 0
          max = params[:budget_max] || Float::INFINITY
          partners = partners.where(collaboration_budget: min..max)
        end

        partners
      end

      def partner_json(partner, detailed: false)
        base = {
          id: partner.id,
          company_name: partner.company_name,
          level: partner.level,
          rating: partner.rating,
          verified: partner.verified,
          niches: partner.niches.pluck(:name),
          locations: partner.locations.pluck(:name)
        }

        return base unless detailed

        base.merge(
          website: partner.website,
          description: partner.description,
          partner_type: partner.partner_type,
          collaboration_budget: partner.collaboration_budget,
          chips_count: partner.chips_count,
          collaboration_success_rate: partner.collaboration_success_rate,
          services: partner.services.active.map { |s| service_json(s) },
          current_kpi: kpi_json(partner.current_kpi)
        )
      end

      def match_json(match)
        {
          partner: partner_json(match[:partner]),
          total_score: match[:total_score],
          compatibility: match[:compatibility],
          roi: match[:roi],
          recommendation: match[:compatibility][:recommendation]
        }
      end

      def service_json(service)
        {
          id: service.id,
          name: service.name,
          price_range: service.price_range,
          duration_days: service.duration_days
        }
      end

      def kpi_json(kpi)
        return nil unless kpi

        {
          average_check: kpi.average_check,
          nps_score: kpi.nps_score,
          deal_cycle_days: kpi.deal_cycle_days,
          monthly_clients: kpi.monthly_clients,
          conversion_rate: kpi.conversion_rate,
          recorded_at: kpi.recorded_at
        }
      end

      def generate_jwt_token(partner)
        JWT.encode(
          { partner_id: partner.id, exp: 24.hours.from_now.to_i },
          Rails.application.credentials.secret_key_base
        )
      end
    end
  end
end
