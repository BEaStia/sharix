# frozen_string_literal: true

ActiveAdmin.register_page 'Dashboard' do
  menu priority: 1, label: proc { I18n.t('active_admin.dashboard') }

  content title: proc { I18n.t('active_admin.dashboard') } do
    columns do
      column do
        panel 'Статистика партнеров' do
          ul do
            li "Всего: #{Partner.count}"
            li "Верифицированных: #{Partner.verified.count}"
            li "Активных: #{Partner.active.count}"
            li "Новых за неделю: #{Partner.where('created_at > ?', 1.week.ago).count}"
          end
        end
      end

      column do
        panel 'Статистика коллабораций' do
          ul do
            li "Всего: #{Collaboration.count}"
            li "В статусе draft: #{Collaboration.status_draft.count}"
            li "Предложено: #{Collaboration.status_proposed.count}"
            li "На переговорах: #{Collaboration.status_negotiating.count}"
            li "Согласовано: #{Collaboration.status_agreed.count}"
            li "Завершено: #{Collaboration.status_completed.count}"
          end
        end
      end

      column do
        panel 'Игровая активность' do
          ul do
            li "Активных игр: #{GameSession.status_active.count + GameSession.status_voting.count}"
            li "Ожидают игроков: #{GameSession.status_waiting.count}"
            li "Завершено игр: #{GameSession.status_finished.count}"
            li "Квестов выполнено: #{PartnerQuest.status_completed.count}"
          end
        end
      end
    end

    columns do
      column do
        panel 'Последние партнеры' do
          table_for Partner.order(created_at: :desc).limit(10) do
            column :company_name do |p|
              link_to p.company_name, admin_partner_path(p)
            end
            column :level
            column :verified
            column :created_at
          end
        end
      end

      column do
        panel 'Последние коллаборации' do
          table_for Collaboration.order(created_at: :desc).limit(10) do
            column :title do |c|
              link_to c.title.truncate(30), admin_collaboration_path(c)
            end
            column :initiator do |c|
              c.initiator.company_name
            end
            column :status do |c|
              status_tag c.status
            end
            column :created_at
          end
        end
      end
    end

    columns do
      column do
        panel 'Распределение по уровням' do
          ul do
            Partner.levels.keys.each do |level|
              li "#{level.capitalize}: #{Partner.where(level: level).count}"
            end
          end
        end
      end

      column do
        panel 'Топ партнеров по фишкам' do
          table_for Partner.order(chips_count: :desc).limit(10) do
            column :company_name do |p|
              link_to p.company_name, admin_partner_path(p)
            end
            column :chips_count
            column :rating
          end
        end
      end

      column do
        panel 'Фоновые задачи (Sidekiq)' do
          stats = Sidekiq::Stats.new
          ul do
            li "Обработано: #{stats.processed}"
            li "Ошибок: #{stats.failed}"
            li "В очереди: #{stats.enqueued}"
            li "Запланировано: #{stats.scheduled_size}"
            li "Повторных: #{stats.retry_size}"
          end
          div style: 'margin-top: 10px;' do
            link_to 'Открыть Sidekiq Dashboard →', '/sidekiq', target: '_blank', class: 'button'
          end
        end
      end
    end
  end
end
