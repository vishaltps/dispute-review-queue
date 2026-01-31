Rails.application.routes.draw do
  resource :session
  resources :passwords, param: :token

  namespace :webhooks do
    resources :disputes, only: [:create]
  end

  scope :reports, controller: :reports, as: :reports do
    get :daily_volume
    get :time_to_decision
  end

  resources :disputes, only: [:index, :show] do
    member do
      patch :transition
    end
    resources :evidences, only: [:new, :create]
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  root "dashboard#index"
end
