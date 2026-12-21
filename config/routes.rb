Rails.application.routes.draw do
  get "up"     => "rails/health#show", as: :rails_health_check
  get "health" => "health#show",        as: :health_check

  root "landing#index"
  resources :tenants, only: [:new, :create]

  get    "login",  to: "sessions#new",     as: :login
  post   "login",  to: "sessions#create"
  delete "logout", to: "sessions#destroy", as: :logout

  get    "totp",         to: "totp#show",          as: :totp
  get    "totp/setup",   to: "totp#setup",         as: :setup_totp
  post   "totp/confirm", to: "totp#confirm_setup", as: :confirm_totp
  delete "totp",         to: "totp#disable",       as: :disable_totp


  get   "password_reset/new",          to: "passwords#new",    as: :new_password_reset
  post  "password_reset",              to: "passwords#create", as: :password_resets
  get   "password_reset/:token/edit",  to: "passwords#edit",   as: :edit_password_reset
  patch "password_reset/:token",       to: "passwords#update", as: :password_reset
  put   "password_reset/:token",       to: "passwords#update"

  resource :payroll_settings, only: [:show, :edit, :update]

  resources :statutory_filings, only: [:index] do
    member do
      post :mark_submitted
    end
    collection do
      post :generate_wcfcb
    end
  end

  resources :reports, only: [:index] do
    collection do
      get :p16
      get :wcfcb
    end
  end

  resources :leave_requests, only: [:index, :show] do
    member do
      post :approve
      post :reject
    end
  end

  resources :profile_change_requests, only: [:index, :show] do
    member do
      post :approve
      post :reject
    end
  end

  resources :my_leave, only: [:index, :new, :create] do
    member do
      post :cancel
    end
  end

  resources :audit_events, only: [:index]
  get  "dashboard", to: "dashboard#show", as: :dashboard
  resources :employees do
    resources :documents, only: [:index] do
      collection do
        get :generate
      end
    end
    collection do
      get :export
      get :import_template
      get :import
      post :import
    end
    member do
      post :reactivate
    end
  end
  resources :users, only: [:index, :new, :create, :destroy] do
    member do
      post :toggle_active
    end
  end

  namespace :webhooks do
    post "disbursements/:tenant_subdomain/:provider", to: "disbursements#create", as: :disbursements
  end

  resources :disbursement_batches, only: [:index, :show] do
    member do
      post :mark_uploaded
      get  :reconcile
      post :reconcile_submit
      post :submit_to_gateway
      post :submit_sftp
      post :retry_failed
      post :simulate_webhook
    end
    collection do
      get :statement_template
    end
  end

  resources :payroll_runs, only: [:index, :show, :create] do
    member do
      get  :export_zra
      get  :export_napsa
      get  :export_nhima
      get  :export_bank
      get  :export_bank_for
      get  :export_sage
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

  namespace :my do
    namespace :api do
      post   "login",   to: "sessions#create"
      delete "logout",  to: "sessions#destroy"
      resources :payslips,        only: [:index, :show]
      resources :leave_requests,  only: [:index, :create]
      resource  :profile,         only: [:show]
      resources :attendance,      only: [:index] do
        collection do
          post :clock_in
          post :clock_out
        end
      end
    end

    get    "login",  to: "sessions#new",     as: :login
    post   "login",  to: "sessions#create"
    delete "logout", to: "sessions#destroy", as: :logout

    root "dashboard#show"

    resource  :family, only: [:show], controller: "family" do
      post :create_dependant_request
      post :update_dependant_request
      post :destroy_dependant_request
      post :create_contact_request
    end

    resources :team_leave_requests, only: [:index] do
      member do
        post :endorse
        post :reject
      end
    end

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

    resource :profile, only: [:show], controller: "profiles" do
          post :create_bank_request
        end
        resource :attendance, only: [:show], controller: "attendance" do
      member do
        post :clock_in
        post :clock_out
      end
    end
  end

  namespace :admin do
    resources :statutory_parameters, only: [:index, :new, :create]
    resources :paye_bands, only: [:index, :new, :create]
  end
  resources :job_requisitions, only: [:index, :show, :new, :create, :edit, :update] do
    member do
      post :close
    end
    resources :candidates, only: [:new, :create]
  end

  resources :candidates, only: [:show] do
    member do
      post :advance_stage
      post :reject
      post :reopen
    end
    resources :interviews, only: [:new, :create]
  end

  resources :interviews, only: [:update]

  resources :training_records, only: [:index, :new, :create, :edit, :update, :destroy]

  resources :disciplinary_cases, only: [:index, :show, :new, :create, :edit, :update] do
    member do
      post :add_meeting
      post :record_decision
      post :close
    end
  end

  resource :consolidated_report, only: [:show]

  resources :onboarding_checklists, only: [:index, :show] do
    member do
      post :complete_task
      post :reopen_task
    end
  end

  resources :attendance_reports, only: [:index] do
    collection do
      get :export
    end
  end
end
