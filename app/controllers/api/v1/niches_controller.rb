# frozen_string_literal: true

module Api
  module V1
    # Контроллер для справочника ниш
    class NichesController < BaseController
      # GET /api/v1/niches
      def index
        niches = Niche.includes(:parent, :children)

        niches = niches.by_level(params[:level]) if params[:level].present?
        niches = niches.where(parent_id: params[:parent_id]) if params[:parent_id].present?
        niches = niches.root if params[:root_only] == 'true'

        render json: { data: niches.map { |n| niche_json(n) } }
      end

      # GET /api/v1/niches/:id
      def show
        niche = Niche.includes(:parent, :children, :partners).find(params[:id])

        render json: { data: niche_json(niche, detailed: true) }
      end

      private

      def niche_json(niche, detailed: false)
        base = {
          id: niche.id,
          name: niche.name,
          level: niche.level,
          parent: niche.parent ? { id: niche.parent.id, name: niche.parent.name } : nil
        }

        return base unless detailed

        base.merge(
          description: niche.description,
          children: niche.children.map { |c| { id: c.id, name: c.name, level: c.level } },
          partners_count: niche.partners.count,
          complementary_niches: niche.complementary_niches.map { |cn| { id: cn.id, name: cn.name } }
        )
      end
    end
  end
end
