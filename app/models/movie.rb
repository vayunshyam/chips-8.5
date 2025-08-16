class Movie < ActiveRecord::Base
  def self.all_ratings
    %w[G PG PG-13 R]
  end

  def self.with_ratings(ratings, sort_by)
    if ratings.nil?
      all.order sort_by
    else
      where(rating: ratings.map(&:upcase)).order sort_by
    end
  end

  # Accepts either:
  # - String (legacy test): returns Faraday.get(string)
  # - Hash: { title:, release_year:, language: } and returns array of unsaved movies
  # Default API key can be overridden in tests.
  def self.find_in_tmdb(query, api_key = '559c532ba145e811adea3499aaccdaf0')
    # Back-compat for the earlier spec
    return Faraday.get(query) if query.is_a?(String)

    title        = query[:title].to_s.strip
    release_year = query[:release_year].presence
    language     = query[:language].presence # use 'en-US' if you want a default; otherwise omit

    base   = 'https://api.themoviedb.org/3/search/movie'
    params = { api_key: api_key, query: title }
    params[:year]     = release_year if release_year.present?
    params[:language] = language     if language.present?

    url = "#{base}?#{URI.encode_www_form(params)}"

    response = Faraday.get(url)
    data     = JSON.parse(response.body) rescue {}
    results  = Array(data['results'])

    # Titles/dates already in DB (to filter out saved movies)
    existing_pairs = Movie.pluck(:title, :release_date).map do |t, d|
      [t.to_s.downcase, (d ? d.to_date.to_s : nil)]
    end

    # Map TMDb results to lightweight hashes
    movies = results.map do |r|
      rd_str = r['release_date'].to_s.strip
      parsed_date = if rd_str.present?
                      # Avoid ternary+rescue; parse safely
                      begin
                        Date.parse(rd_str)
                      rescue ArgumentError
                        nil
                      end
                    else
                      nil
                    end

      {
        title:        r['title'].to_s,
        release_date: parsed_date,
        rating:       'R',          # per assignment
        overview:     r['overview'],
        tmdb_id:      r['id']
      }
    end

    # Filter out movies already saved (by title + release_date)
    movies.reject do |m|
      pair = [m[:title].downcase, (m[:release_date] ? m[:release_date].to_s : nil)]
      existing_pairs.include?(pair)
    end
  end
end
