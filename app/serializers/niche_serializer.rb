# frozen_string_literal: true

class NicheSerializer < BaseSerializer
  protected

  def serialize(niche)
    {
      id: niche.id,
      name: niche.name,
      description: niche.description,
      level: niche.level,
      parent: niche.parent ? { id: niche.parent.id, name: niche.parent.name } : nil
    }.tap do |hash|
      hash[:children] = niche.children.map { |c| { id: c.id, name: c.name, level: c.level } } if include?(:include_children)
      hash[:partners_count] = niche.partners.count if include?(:include_counts)
    end
  end
end
