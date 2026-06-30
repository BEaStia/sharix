# frozen_string_literal: true

module Api
  module V1
    # Контроллер для управления услугами партнера
    class ServicesController < BaseController
      before_action :set_service, only: %i[show update destroy]

      # GET /api/v1/services
      def index
        services = current_partner.services.includes(:niche)
        services = services.active if params[:active_only] == 'true'

        render json: { data: services.map { |s| service_json(s) } }
      end

      # GET /api/v1/services/:id
      def show
        render json: { data: service_json(@service, detailed: true) }
      end

      # POST /api/v1/services
      def create
        service = current_partner.services.build(service_params)

        if service.save
          render json: { data: service_json(service) }, status: :created
        else
          render json: { errors: service.errors.full_messages }, status: :unprocessable_entity
        end
      end

      # PUT /api/v1/services/:id
      def update
        if @service.update(service_params)
          render json: { data: service_json(@service) }
        else
          render json: { errors: @service.errors.full_messages }, status: :unprocessable_entity
        end
      end

      # DELETE /api/v1/services/:id
      def destroy
        @service.update!(active: false)
        head :no_content
      end

      private

      def set_service
        @service = current_partner.services.find(params[:id])
      end

      def service_params
        params.require(:service).permit(
          :name, :description, :price_from, :price_to, :duration_days, :niche_id, :active
        )
      end

      def service_json(service, detailed: false)
        base = {
          id: service.id,
          name: service.name,
          price_range: service.price_range,
          price_from: service.price_from,
          price_to: service.price_to,
          duration_days: service.duration_days,
          active: service.active
        }

        return base unless detailed

        base.merge(
          description: service.description,
          niche: service.niche ? { id: service.niche.id, name: service.niche.name } : nil,
          average_price: service.average_price,
          created_at: service.created_at,
          updated_at: service.updated_at
        )
      end
    end
  end
end
