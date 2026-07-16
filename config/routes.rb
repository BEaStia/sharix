# frozen_string_literal: true

require 'sidekiq/web'

Rails.application.routes.draw do
  mount ActionCable.server => '/cable'

  # Redirect to localhost from 127.0.0.1 to use same IP address with Vite server
  constraints(host: "127.0.0.1") do
    get "(*path)", to: redirect { |params, req| "#{req.protocol}localhost:#{req.port}/#{params[:path]}" }
  end
  root 'web/home#index'
  scope module: :web do
    resources :partners, only: %i[index show]
    get 'calculator', to: 'calculator#index'
    get 'onboarding', to: 'onboarding#index'
    post 'onboarding/draft', to: 'onboarding#save_draft'
    post 'onboarding/submit', to: 'onboarding#submit'
    delete 'onboarding', to: 'onboarding#clear'
    get 'telegram-mini-app', to: 'telegram_mini_apps#show'
    post 'telegram-mini-app/session', to: 'telegram_mini_apps#create', as: :telegram_mini_app_session
    resources :games, path: 'game', only: %i[index show create] do
      post :join, on: :collection
      get :state, on: :member
      post :assistant_hint, on: :member
      post :vote, on: :member
      post :propose_final, on: :member
      post :sign_agreement, on: :member
      post :kick, on: :member
      post :ban, on: :member
      post :force_advance, on: :member
    end
  end
  # ActiveAdmin
  devise_for :admin_users, ActiveAdmin::Devise.config
  ActiveAdmin.routes(self)

  # Sidekiq Web UI (защищён через Basic Auth в initializer)
  mount Sidekiq::Web => '/sidekiq'

  # Swagger UI
  mount Rswag::Ui::Engine => '/api-docs'
  mount Rswag::Api::Engine => '/api-docs'

  namespace :api do
    namespace :v1 do
      # Partners
      resources :partners do
        member do
          get :matches
          get :kpis
        end
        collection do
          get :search
        end
      end

      # Niches
      resources :niches, only: %i[index show]

      # Services
      resources :services

      # Locations
      resources :locations, only: %i[index show]

      # Collaborations
      resources :collaborations do
        member do
          post :propose
          post :accept
          post :reject
          get :roi
        end
      end

      # Quests
      resources :quests, only: %i[index show] do
        member do
          post :start
          post :complete
        end
      end

      # Game
      namespace :game do
        resources :sessions do
          member do
            post :join
            post :start
            post :roll
            post :submit_collaboration
            post :vote
            post :swap_card
            post :propose_final
            post :sign_agreement
            get :state
          end
        end
        resources :cards, only: %i[index show]
      end

      # Calculator
      namespace :calculator do
        post :compatibility
        post :roi
        post :partner_score
      end

      # Telegram webhook
      post 'telegram/webhook', to: 'telegram#webhook'
    end
  end

  # Health check
  get 'up' => 'rails/health#show', as: :rails_health_check
  get 'health', to: 'health#show'
end
