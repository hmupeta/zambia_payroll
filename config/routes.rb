Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  # Apex domain: landing + self-service company signup
  root "landing#index"
  resources :tenants, only: [:new, :create]

  # Tenant subdomain auth
  get  "login",  to: "sessions#new",     as: :login
  post "login",  to: "sessions#create"
  delete "logout", to: "sessions#destroy", as: :logout

  # Tenant-scoped app
  resources :employees
  resources :payroll_runs, only: [:index, :show, :create] do
    member do
      get :export_zra
      get :export_napsa
      get :export_nhima
      get :export_bank
      post :lock
    end
  end

  resources :payslips, only: [] do
    member do
      get :download_pdf
    end
  end
end
