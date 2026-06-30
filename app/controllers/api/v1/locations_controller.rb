# frozen_string_literal: true

module Api
  module V1
    # Контроллер для справочника локаций
    class LocationsController < BaseController
      # GET /api/v1/locations
      def index
        locations = Location.includes(:parent, :children)

        locations = locations.where(location_type: params[:location_type]) if params[:location_type].present?
        locations = locations.where(parent_id: params[:parent_id]) if params[:parent_id].present?

        render json: { data: locations.map { |l| location_json(l) } }
      end

      # GET /api/v1/locations/:id
      def show
        location = Location.includes(:parent, :children, :partners).find(params[:id])

        render json: { data: location_json(location, detailed: true) }
      end

      private

      def location_json(location, detailed: false)
        base = {
          id: location.id,
          name: location.name,
          location_type: location.location_type,
          full_path: location.full_path,
          parent: location.parent ? { id: location.parent.id, name: location.parent.name } : nil
        }

        return base unless detailed

        base.merge(
          children: location.children.map { |c| { id: c.id, name: c.name, location_type: c.location_type } },
          partners_count: location.partners.count
        )
      end
    end
  end
end
