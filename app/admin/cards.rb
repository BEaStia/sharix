# frozen_string_literal: true

ActiveAdmin.register Card do
  menu parent: 'Игра', priority: 3

  permit_params :name, :description, :level, :niche_id, :image_url, :special, :special_type

  filter :name
  filter :level, as: :select, collection: Card.levels
  filter :special
  filter :niche

  scope :all, default: true
  scope(:regular) { |scope| scope.regular }
  scope(:special_cards) { |scope| scope.special_cards }
  scope(:local) { |scope| scope.level_local }
  scope(:city) { |scope| scope.level_city }
  scope(:federal) { |scope| scope.level_federal }
  scope(:global) { |scope| scope.level_global }

  index do
    selectable_column
    id_column
    column :name
    column :level
    column :niche do |c|
      c.niche&.name
    end
    column :special
    column :special_type
    actions
  end

  show do
    attributes_table do
      row :id
      row :name
      row :description
      row :level
      row :niche do |c|
        link_to c.niche.name, admin_niche_path(c.niche) if c.niche
      end
      row :image_url
      row :special
      row :special_type
      row :created_at
    end

    active_admin_comments
  end

  form do |f|
    f.inputs do
      f.input :name
      f.input :description
      f.input :level, as: :select, collection: Card.levels.keys
      f.input :niche, as: :select, collection: Niche.all.map { |n| [n.name, n.id] }
      f.input :image_url
      f.input :special
      f.input :special_type, as: :select, collection: Card::SPECIAL_TYPES
    end
    f.actions
  end
end
