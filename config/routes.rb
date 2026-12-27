Rails.application.routes.draw do
  # www.mssh.online → mssh.online, keeping the path and query
  constraints(host: /\Awww\./) do
    get "(*path)", to: redirect(status: 301) { |_params, request| "#{request.protocol}#{request.host.delete_prefix("www.")}#{request.fullpath}" },
                   format: false
  end

  root "pages#home"

  get "releases", to: "releases#index"
  get "download/:id", to: "downloads#show", as: :download
  get "features", to: "pages#features"
  get "security", to: "pages#security"
  get "donate", to: "pages#donate"

  get "feedback", to: "feedbacks#new", as: :new_feedback
  post "feedback", to: "feedbacks#create", as: :feedbacks
  get "feedback/thanks", to: "feedbacks#thanks", as: :feedback_thanks

  # sendBeacon target for section dwell times; see app/javascript/controllers/section_tracker_controller.js
  post "t", to: "tracking#create", as: :tracking

  namespace :admin do
    root "dashboard#show"
    get "features", to: "dashboard#features", as: :features_stats
    resources :feedbacks, only: %i[index show update destroy]
    resources :releases, except: :show
  end

  get "up" => "rails/health#show", as: :rails_health_check
  get "sitemap.xml", to: "pages#sitemap", as: :sitemap, defaults: { format: :xml }
  # Not a file in public/: those are cached for a year, and the sitemap needs the full address
  get "robots.txt", to: "pages#robots", as: :robots, defaults: { format: :text }
end
