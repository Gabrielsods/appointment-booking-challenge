Rails.application.routes.draw do
  resources :appointments, only: [ :index, :create, :show ] do
    member do
      patch :cancel
    end
  end
end
