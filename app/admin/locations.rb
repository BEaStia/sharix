# frozen_string_literal: true

ActiveAdmin.register Location do
  menu parent: 'Справочники', priority: 2

  permit_params :name, :location_type, :parent_id, :latitude, :longitude

  filter :name
  filter :location_type, as: :select, collection: Location.location_types
  filter :parent

  scope :all, default: true
  scope(:cities) { |scope| scope.cities }
  scope(:regions) { |scope| scope.regions }
  scope(:countries) { |scope| scope.countries }

  index do
    selectable_column
    id_column
    column :name
    column :location_type
    column :parent do |l|
      l.parent&.name
    end
    column 'Партнеров' do |l|
      l.partners.count
    end
    actions
  end

  show do
    attributes_table do
      row :id
      row :name
      row :location_type
      row :parent do |l|
        link_to l.parent.name, admin_location_path(l.parent) if l.parent
      end
      row :latitude
      row :longitude
      row 'Полный путь' do |l|
        l.full_path
      end
      row :created_at
    end

    panel 'Дочерние локации' do
      table_for location.children do
        column :name do |l|
          link_to l.name, admin_location_path(l)
        end
        column :location_type
      end
    end

    active_admin_comments
  end

  form do |f|
    f.inputs do
      f.input :name
      f.input :location_type, as: :select, collection: Location.location_types.keys
      f.input :parent, as: :select, collection: Location.all.map { |l| [l.full_path, l.id] }
      f.input :latitude
      f.input :longitude
    end
    f.actions
  end
end
