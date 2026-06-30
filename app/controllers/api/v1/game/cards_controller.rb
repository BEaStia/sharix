# frozen_string_literal: true

module Api
  module V1
    module Game
      # Контроллер для игровых карточек
      class CardsController < BaseController
        # GET /api/v1/game/cards
        def index
          cards = Card.includes(:niche)

          cards = cards.by_level(params[:level]) if params[:level].present?
          cards = cards.regular if params[:regular_only] == 'true'
          cards = cards.special_cards if params[:special_only] == 'true'

          render json: { data: cards.map { |c| card_json(c) } }
        end

        # GET /api/v1/game/cards/:id
        def show
          card = Card.find(params[:id])

          render json: { data: card_json(card, detailed: true) }
        end

        private

        def card_json(card, detailed: false)
          base = {
            id: card.id,
            name: card.name,
            level: card.level,
            special: card.special,
            special_type: card.special_type
          }

          return base unless detailed

          base.merge(
            description: card.description,
            image_url: card.image_url,
            niche: card.niche ? { id: card.niche.id, name: card.niche.name } : nil
          )
        end
      end
    end
  end
end
