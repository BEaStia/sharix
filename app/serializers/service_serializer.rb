# frozen_string_literal: true

class ServiceSerializer < BaseSerializer
  protected

  def serialize(service)
    {
      id: service.id,
      name: service.name,
      description: service.description,
      price_from: money(service.price_from),
      price_to: money(service.price_to),
      price_range: service.price_range,
      average_price: money(service.average_price),
      duration_days: service.duration_days,
      active: service.active,
      niche: service.niche&.name
    }
  end
end
