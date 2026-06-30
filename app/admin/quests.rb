# frozen_string_literal: true

ActiveAdmin.register Quest do
  menu parent: 'Игра', priority: 2

  permit_params :title, :description, :instructions, :quest_type, :difficulty,
                :time_limit_minutes, :reward_chips, :active, :target_niche_id

  filter :title
  filter :quest_type, as: :select, collection: Quest.quest_types
  filter :difficulty, as: :select, collection: Quest.difficulties
  filter :active

  scope :all, default: true
  scope(:active) { |scope| scope.active }
  scope(:collaboration) { |scope| scope.quest_type_collaboration }
  scope(:networking) { |scope| scope.quest_type_networking }
  scope(:unconventional) { |scope| scope.quest_type_unconventional }

  index do
    selectable_column
    id_column
    column :title
    column :quest_type
    column :difficulty
    column :time_limit_minutes
    column :reward_chips
    column :active
    actions
  end

  show do
    attributes_table do
      row :id
      row :title
      row :description
      row :instructions
      row :quest_type
      row :difficulty
      row :time_limit_minutes
      row :reward_chips
      row :active
      row :target_niche do |q|
        q.target_niche&.name
      end
      row :created_at
    end

    panel 'Статистика' do
      para "Всего назначено: #{Quest.find(quest.id).partner_quests.count}"
      para "Выполнено: #{Quest.find(quest.id).partner_quests.status_completed.count}"
      para "Провалено: #{Quest.find(quest.id).partner_quests.status_failed.count}"
    end

    active_admin_comments
  end

  form do |f|
    f.inputs 'Основное' do
      f.input :title
      f.input :description
      f.input :instructions
    end

    f.inputs 'Параметры' do
      f.input :quest_type, as: :select, collection: Quest.quest_types.keys
      f.input :difficulty, as: :select, collection: Quest.difficulties.keys
      f.input :time_limit_minutes
      f.input :reward_chips
      f.input :active
    end

    f.inputs 'Целевая ниша' do
      f.input :target_niche, as: :select, collection: Niche.all.map { |n| [n.name, n.id] }
    end

    f.actions
  end
end
