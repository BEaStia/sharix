# frozen_string_literal: true

ActiveAdmin.register Niche do
  menu parent: 'Справочники', priority: 1

  permit_params :name, :description, :level, :parent_id, :position

  filter :name
  filter :level, as: :select, collection: Niche.levels
  filter :parent

  scope :all, default: true
  scope(:root) { |scope| scope.root }
  scope(:local) { |scope| scope.level_local }
  scope(:city) { |scope| scope.level_city }
  scope(:federal) { |scope| scope.level_federal }
  scope(:global) { |scope| scope.level_global }

  index do
    selectable_column
    id_column
    column :name
    column :level
    column :parent do |n|
      n.parent&.name
    end
    column 'Партнеров' do |n|
      n.partners.count
    end
    column 'Карточек' do |n|
      n.cards.count
    end
    actions
  end

  show do
    attributes_table do
      row :id
      row :name
      row :description
      row :level
      row :parent do |n|
        link_to n.parent.name, admin_niche_path(n.parent) if n.parent
      end
      row :position
      row :created_at
    end

    panel 'Дочерние ниши' do
      table_for niche.children do
        column :name do |n|
          link_to n.name, admin_niche_path(n)
        end
        column :level
      end
    end

    panel 'Комплементарные ниши' do
      table_for niche.niche_complementarities do
        column :complementary_niche do |nc|
          link_to nc.complementary_niche.name, admin_niche_path(nc.complementary_niche)
        end
        column :compatibility_score
        column :relationship
      end
    end

    active_admin_comments
  end

  form do |f|
    f.inputs do
      f.input :name
      f.input :description
      f.input :level, as: :select, collection: Niche.levels.keys
      f.input :parent, as: :select, collection: Niche.all.map { |n| [n.name, n.id] }
      f.input :position
    end
    f.actions
  end
end
