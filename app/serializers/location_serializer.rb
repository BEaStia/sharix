# frozen_string_literal: true

class LocationSerializer < BaseSerializer
  protected

  def serialize(location)
    {
      id: location.id,
      name: location.name,
      location_type: location.location_type,
      full_path: location.full_path,
      parent: location.parent ? { id: location.parent.id, name: location.parent.name } : nil
    }.tap do |hash|
      hash[:children] = location.children.map { |c| { id: c.id, name: c.name, location_type: c.location_type } } if include?(:include_children)
      hash[:partners_count] = location.partners.count if include?(:include_counts)
    end
  end
end
