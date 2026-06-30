# frozen_string_literal: true

class CardSerializer < BaseSerializer
  protected

  def serialize(card)
    {
      id: card.id,
      name: card.name,
      description: card.description,
      level: card.level,
      image_url: card.image_url,
      special: card.special,
      special_type: card.special_type,
      niche: card.niche&.name
    }
  end
end
