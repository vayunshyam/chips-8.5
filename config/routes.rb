Rottenpotatoes::Application.routes.draw do
  resources :movies
  root to: redirect('/movies')

  # Search page + submit
  get  '/search', to: 'movies#search_tmdb', as: :search_movies
  post '/search', to: 'movies#search_tmdb'

  # Add movie from search results
  post '/add_movie', to: 'movies#add_movie', as: :add_movie
end
