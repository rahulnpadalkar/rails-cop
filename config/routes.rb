Rails.application.routes.draw do
  devise_for :users

  root "posts#index"

  resources :posts do
    resources :comments, only: [:create, :destroy]
    member do
      post :publish
      post :feature
    end
  end

  resources :users, only: [:index, :show, :edit, :update]
  resources :categories, only: [:index, :show]

  namespace :admin do
    root "dashboard#index"
    resources :users
    resources :posts
    resources :comments, only: [:index, :destroy]
    get :reports, to: "dashboard#reports"
    get :analytics, to: "dashboard#analytics"
  end

  resources :reports, only: [:index]
  get "/reports/export", to: "reports#export"

  get "/dashboard", to: "dashboard#index"
  get "/profile", to: "users#profile"
  post "/users/:id/ban", to: "users#ban", as: :ban_user
  post "/users/:id/promote", to: "users#promote", as: :promote_user
end
