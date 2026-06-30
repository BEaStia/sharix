# frozen_string_literal: true

ActiveAdmin.register Partner do
  menu parent: 'Партнеры', priority: 1

  permit_params :company_name, :website, :inn, :description,
                :contact_email, :contact_phone, :telegram_id, :telegram_username,
                :partner_type, :collaboration_budget, :level, :verified, :active,
                :rating, :password, :password_confirmation,
                niche_ids: [], location_ids: []

  filter :company_name
  filter :contact_email
  filter :partner_type, as: :select, collection: Partner.partner_types
  filter :level, as: :select, collection: Partner.levels
  filter :verified
  filter :active
  filter :created_at

  scope :all, default: true
  scope(:verified) { |scope| scope.verified }
  scope(:unverified) { |scope| scope.where(verified: false) }
  scope(:local) { |scope| scope.level_local }
  scope(:city) { |scope| scope.level_city }
  scope(:federal) { |scope| scope.level_federal }
  scope(:global) { |scope| scope.level_global }

  index do
    selectable_column
    id_column
    column :company_name
    column :contact_email
    column :partner_type
    column :level
    column :collaboration_budget do |partner|
      number_to_currency(partner.collaboration_budget, unit: '₽', precision: 0)
    end
    column :rating
    column :verified
    column :chips_count
    column :created_at
    actions
  end

  show do
    attributes_table do
      row :id
      row :company_name
      row :website
      row :inn
      row :description
      row :contact_email
      row :contact_phone
      row :telegram_id
      row :telegram_username
      row :partner_type
      row :level
      row :collaboration_budget do |partner|
        number_to_currency(partner.collaboration_budget, unit: '₽', precision: 0)
      end
      row :verified
      row :verified_at
      row :active
      row :rating
      row :chips_count
      row :completed_collaborations_count
      row :total_collaborations_count
      row :created_at
      row :updated_at
    end

    panel 'Ниши' do
      table_for partner.niches do
        column :name
        column :level
      end
    end

    panel 'Локации' do
      table_for partner.locations do
        column :name
        column :location_type
      end
    end

    panel 'Услуги' do
      table_for partner.services do
        column :name
        column :price_from
        column :price_to
        column :duration_days
        column :active
      end
    end

    panel 'KPI' do
      if partner.current_kpi
        kpi = partner.current_kpi
        attributes_table_for kpi do
          row :average_check
          row :nps_score
          row :deal_cycle_days
          row :monthly_clients
          row :conversion_rate
          row :recorded_at
        end
      else
        para 'Нет данных KPI'
      end
    end

    active_admin_comments
  end

  form do |f|
    f.inputs 'Основная информация' do
      f.input :company_name
      f.input :website
      f.input :inn
      f.input :description
    end

    f.inputs 'Контакты' do
      f.input :contact_email
      f.input :contact_phone
      f.input :telegram_id
      f.input :telegram_username
    end

    f.inputs 'Бизнес' do
      f.input :partner_type, as: :select, collection: Partner.partner_types.keys
      f.input :level, as: :select, collection: Partner.levels.keys
      f.input :collaboration_budget
    end

    f.inputs 'Статус' do
      f.input :verified
      f.input :active
      f.input :rating
    end

    f.inputs 'Ниши' do
      f.input :niches, as: :check_boxes, collection: Niche.all.map { |n| [n.name, n.id] }
    end

    f.inputs 'Локации' do
      f.input :locations, as: :check_boxes, collection: Location.all.map { |l| [l.name, l.id] }
    end

    f.inputs 'Пароль' do
      f.input :password
      f.input :password_confirmation
    end

    f.actions
  end

  action_item :verify, only: :show do
    link_to 'Верифицировать', verify_admin_partner_path(partner), method: :put unless partner.verified?
  end

  member_action :verify, method: :put do
    resource.update!(verified: true, verified_at: Time.current)
    redirect_to admin_partner_path(resource), notice: 'Партнер верифицирован!'
  end

  batch_action :verify do |ids|
    batch_action_collection.find(ids).each do |partner|
      partner.update!(verified: true, verified_at: Time.current)
    end
    redirect_to collection_path, notice: 'Партнеры верифицированы!'
  end
end
