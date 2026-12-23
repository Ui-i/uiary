Rails.application.routes.draw do
  devise_for :users

  root 'hello#index'
  get 'hello/index' => 'hello#index'
  get 'hello/link' => 'hello#link'

  get 'logs/ca' => 'logs#ca'
  get 'logs/graph' => 'logs#graph'
  get 'logs/intro' => 'logs#intro'

  resources :logs

  resources :users, only: [:show] do
    member do
      post :create_tag
      delete "destroy_tag/:tag_id", action: :destroy_tag, as: :destroy_tag
    end
  end

  resources :tags, only: [:create, :destroy]
end