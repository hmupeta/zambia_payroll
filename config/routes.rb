Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  root "landing#index"
  resources :tenants, only: [:new, :create]

  # Tenant staff auth
  get    "login",  to: "sessions#new",     as: :login
  post   "login",  to: "sessions#create"
  delete "logout", to: "sessions#destroy", as: :logout

  # Password reset
  get   "password_reset/new",          to: "passwords#new",    as: :new_password_reset
  post  "password_reset",              to: "passwords#create", as: :password_resets
  get   "password_reset/:token/edit",  to: "passwords#edit",   as: :edit_password_reset
  patch "password_reset/:token",       to: "passwords#update", as: :password_reset
  put   "password_reset/:token",       to: "passwords#update"

  # Leave approvals (HR / Payroll Manager)
  resources :leave_requests, only: [:index, :show] do
    member do
      post :approve
      post :reject
    end
  end

  # Tenant-scoped admin app
  resources :employees
  resources :users, only: [:index, :new, :create, :destroy] do
    member do
      post :toggle_active
    end
  end

  resources :payroll_runs, only: [:index, :show, :create] do
    member do
      get  :export_zra
      get  :export_napsa
      get  :export_nhima
      get  :export_bank
      get  :export_bank_for
      post :submit_for_approval
      post :approve
      post :reject
      post :lock
    end
  end

  resources :payslips, only: [] do
    member do
      get :download_pdf
    end
  end

  # Employee Self-Service Portal
  namespace :my do
    get    "login",  to: "sessions#new",     as: :login
    post   "login",  to: "sessions#create"
    delete "logout", to: "sessions#destroy", as: :logout

    root "dashboard#show"

    resources :payslips, only: [:index, :show] do
      member do
        get :download_pdf
      end
    end

    resources :leave_requests, only: [:index, :show, :new, :create] do
      member do
        post :cancel
      end
    end

    resource :profile, only: [:show], controller: "profiles"
  end

  # System Admin
  namespace :admin do
    resources :statutory_parameters, only: [:index, :new, :create]
    resources :paye_bands, only: [:index, :new, :create]
  end
end
