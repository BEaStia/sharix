# frozen_string_literal: true

ActiveAdmin.register Collaboration do
  menu parent: 'Коллаборации', priority: 1

  permit_params :title, :description, :status, :initiator_id, :target_id,
                :estimated_roi, :actual_roi, :agreement_text

  filter :title
  filter :status, as: :select, collection: Collaboration.statuses
  filter :initiator, as: :select, collection: -> { Partner.all.map { |p| [p.company_name, p.id] } }
  filter :target, as: :select, collection: -> { Partner.all.map { |p| [p.company_name, p.id] } }
  filter :estimated_roi
  filter :created_at

  scope :all, default: true
  scope(:draft) { |scope| scope.status_draft }
  scope(:proposed) { |scope| scope.status_proposed }
  scope(:negotiating) { |scope| scope.status_negotiating }
  scope(:agreed) { |scope| scope.status_agreed }
  scope(:completed) { |scope| scope.status_completed }
  scope(:rejected) { |scope| scope.status_rejected }

  index do
    selectable_column
    id_column
    column :title
    column :initiator do |c|
      link_to c.initiator.company_name, admin_partner_path(c.initiator) if c.initiator
    end
    column :target do |c|
      link_to c.target.company_name, admin_partner_path(c.target) if c.target
    end
    column :status do |c|
      status_tag c.status
    end
    column :estimated_roi do |c|
      "#{c.estimated_roi}%" if c.estimated_roi
    end
    column :votes_count
    column :created_at
    actions
  end

  show do
    attributes_table do
      row :id
      row :title
      row :description
      row :status do |c|
        status_tag c.status
      end
      row :initiator do |c|
        link_to c.initiator.company_name, admin_partner_path(c.initiator) if c.initiator
      end
      row :target do |c|
        link_to c.target.company_name, admin_partner_path(c.target) if c.target
      end
      row :card do |c|
        c.card&.name
      end
      row :quest do |c|
        c.quest&.title
      end
      row :game_session
      row :round
      row :estimated_roi do |c|
        "#{c.estimated_roi}%" if c.estimated_roi
      end
      row :actual_roi do |c|
        "#{c.actual_roi}%" if c.actual_roi
      end
      row :votes_count
      row :agreed_at
      row :completed_at
      row :created_at
    end

    panel 'Гипотезы' do
      if collaboration.hypotheses.any?
        table_for collaboration.hypotheses do
          column('Название') { |h| h['title'] }
          column('Описание') { |h| h['description'] }
        end
      else
        para 'Нет гипотез'
      end
    end

    panel 'ROI расчет' do
      if collaboration.roi_calculation.present?
        pre JSON.pretty_generate(collaboration.roi_calculation)
      else
        para 'Расчет не проведен'
      end
    end

    active_admin_comments
  end

  form do |f|
    f.inputs 'Основное' do
      f.input :title
      f.input :description
      f.input :status, as: :select, collection: Collaboration.statuses.keys
    end

    f.inputs 'Участники' do
      f.input :initiator, as: :select, collection: Partner.all.map { |p| [p.company_name, p.id] }
      f.input :target, as: :select, collection: Partner.all.map { |p| [p.company_name, p.id] }
    end

    f.inputs 'ROI' do
      f.input :estimated_roi
      f.input :actual_roi
    end

    f.inputs 'Соглашение' do
      f.input :agreement_text
    end

    f.actions
  end

  action_item :calculate_roi, only: :show do
    if collaboration.target.present?
      link_to 'Рассчитать ROI', calculate_roi_admin_collaboration_path(collaboration), method: :put
    end
  end

  member_action :calculate_roi, method: :put do
    resource.calculate_roi!
    redirect_to admin_collaboration_path(resource), notice: 'ROI рассчитан!'
  end
end
