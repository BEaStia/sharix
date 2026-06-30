# frozen_string_literal: true

ActiveAdmin.register GameSession do
  menu parent: 'Игра', priority: 1

  permit_params :name, :status, :max_rounds, :max_participants, :moderator_id

  filter :name
  filter :status, as: :select, collection: GameSession.statuses
  filter :moderator, as: :select, collection: -> { Partner.all.map { |p| [p.company_name, p.id] } }
  filter :created_at

  scope :all, default: true
  scope(:waiting) { |scope| scope.status_waiting }
  scope(:active) { |scope| scope.status_active }
  scope(:voting) { |scope| scope.status_voting }
  scope(:finished) { |scope| scope.status_finished }

  index do
    selectable_column
    id_column
    column :name
    column :join_code
    column :status do |s|
      status_tag s.status
    end
    column :current_round
    column :max_rounds
    column 'Участники' do |s|
      "#{s.game_participants.count} / #{s.max_participants}"
    end
    column :moderator do |s|
      link_to s.moderator.company_name, admin_partner_path(s.moderator) if s.moderator
    end
    column :started_at
    column :created_at
    actions
  end

  show do
    attributes_table do
      row :id
      row :name
      row :join_code
      row :status do |s|
        status_tag s.status
      end
      row :current_round
      row :max_rounds
      row :max_participants
      row :moderator do |s|
        link_to s.moderator.company_name, admin_partner_path(s.moderator) if s.moderator
      end
      row :started_at
      row :finished_at
      row :created_at
    end

    panel 'Участники' do
      table_for game_session.game_participants.by_turn_order do
        column :turn_order
        column :partner do |p|
          link_to p.partner.company_name, admin_partner_path(p.partner)
        end
        column :position
        column :current_level
        column :chips
        column :is_current_turn
      end
    end

    panel 'Коллаборации этой игры' do
      table_for game_session.collaborations do
        column :title
        column :initiator do |c|
          c.initiator.company_name
        end
        column :round
        column :votes_count
        column :status
      end
    end

    active_admin_comments
  end

  form do |f|
    f.inputs do
      f.input :name
      f.input :max_rounds
      f.input :max_participants
      f.input :moderator, as: :select, collection: Partner.all.map { |p| [p.company_name, p.id] }
    end
    f.actions
  end
end
