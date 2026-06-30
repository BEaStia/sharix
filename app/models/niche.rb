# frozen_string_literal: true

# Ниша бизнеса
class Niche < ApplicationRecord
  enum :level, { local: 0, city: 1, federal: 2, global: 3 }, prefix: true

  # Self-referential for hierarchy
  belongs_to :parent, class_name: 'Niche', optional: true
  has_many :children, class_name: 'Niche', foreign_key: 'parent_id', dependent: :nullify, inverse_of: :parent

  # Associations
  has_many :partner_niches, dependent: :destroy
  has_many :partners, through: :partner_niches

  has_many :services, dependent: :nullify
  has_many :cards, dependent: :nullify
  has_many :quests, foreign_key: 'target_niche_id', dependent: :nullify, inverse_of: :target_niche

  # Complementarity
  has_many :niche_complementarities, dependent: :destroy
  has_many :complementary_niches, through: :niche_complementarities, source: :complementary_niche

  has_many :reverse_complementarities,
           class_name: 'NicheComplementarity',
           foreign_key: 'complementary_niche_id',
           dependent: :destroy,
           inverse_of: :complementary_niche

  # Validations
  validates :name, presence: true

  # Scopes
  scope :root, -> { where(parent_id: nil) }
  scope :by_level, ->(level) { where(level: level) }

  def siblings
    return self.class.root if parent_id.nil?

    parent.children.where.not(id: id)
  end

  def complementary_to?(other_niche)
    niche_complementarities.exists?(complementary_niche_id: other_niche.id) ||
      reverse_complementarities.exists?(niche_id: other_niche.id)
  end

  def complementarity_score(other_niche)
    comp = niche_complementarities.find_by(complementary_niche_id: other_niche.id) ||
           reverse_complementarities.find_by(niche_id: other_niche.id)
    comp&.compatibility_score || 0.3
  end
end
