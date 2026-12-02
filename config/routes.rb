Rails.application.routes.draw do
  # root "appointments#index"

  resources :users
  resources :professionals

  resources :appointments, only: [ :index, :create, :show ] do
    member do
      patch :cancel
    end
  end
end
