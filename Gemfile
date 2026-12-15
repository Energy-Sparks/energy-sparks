# frozen_string_literal: true

source 'https://rubygems.org'

ruby '~> 3.4.13'

gem 'rails', '~> 8.1.4'

# Core
gem 'awesome_print'
gem 'benchmark'
gem 'bootsnap'
gem 'image_processing', '~> 2.3' # https://guides.rubyonrails.org/active_storage_overview.html#transforming-images
gem 'jbuilder', '~> 2.15' # Build JSON APIs with ease. Read more: https://github.com/rails/jbuilder
gem 'mini_magick' # for image_processing
gem 'puma' # Use Puma as the app server
gem 'rack'
gem 'rack-attack'
gem 'rack-canonical-host' # Redirect www to root
gem 'rexml' # ruby 3 related - seems like should be a dependency of bootsnap
gem 'ruby-limiter'
gem 'solid_cache'
gem 'sprockets-rails'
gem 'stateful_enum' # extends ActiveRecord::Enum with state
gem 'tzinfo'
gem 'wisper' # publish subscribe for ruby objects

# Database/Data
gem 'after_party' # load data after deploy
gem 'auto_strip_attributes', '~> 3.0'
gem 'closed_struct'
gem 'pg'
gem 'pg_search'
gem 'scenic'

# analytics
gem 'energy-sparks_analytics', path: 'analytics'
gem 'interpolate' # upstream repository archived since 2018
# Using master due to it having a patch which doesn't override Enumerable#sum if it's already defined
# Last proper release does that, causing all kinds of weird behaviour (+ not defined etc)
gem 'statsample', github: 'Energy-Sparks/statsample', branch: 'ruby32'

# Assets
gem 'active_storage_validations'
gem 'bootstrap4-datetime-picker-rails' # For tempus dominus date picker
gem 'dartsass-rails'
gem 'font-awesome-sass'
gem 'importmap-rails'
gem 'jquery-rails' # Use jquery as the JavaScript library
gem 'momentjs-rails'
gem 'sassc', path: 'sassc' # dummy gem for https://github.com/FortAwesome/font-awesome-sass/issues/221
gem 'terser'

# Pagination
gem 'pagy'

# Geocoding
gem 'geocoder'
gem 'rgeo-geojson'

# APIs / remote services
gem 'aws-sdk-s3'
gem 'eventbrite_sdk' # Eventbrite for training page
gem 'faraday'
gem 'faraday-follow_redirects'
gem 'faraday-retry'
gem 'MailchimpMarketing', github: 'Energy-Sparks/mailchimp-marketing-ruby', branch: 'ldodds-patch-1'
gem 'mailgun_rails' # Email service
gem 'mechanize' # For GIAS data downloader
gem 'net-sftp'
gem 'rss'
gem 'twilio-ruby' # For SMS notifications

# Email
gem 'bootstrap-email'
gem 'premailer-rails' # Used to handle mail processing for the admin mailer

# Frontend
gem 'bootstrap', '~> 5.3'
gem 'cocoon' # nested forms
gem 'simple_form'
gem 'sortablejs-rails'
gem 'tom-select-rails', '~> 2.5'
gem 'view_component'

# JS Templating
gem 'handlebars_assets'
# Template variables
gem 'mustache', '~> 1.1'

# Auth & Users
gem 'cancancan', '~> 3' # Use cancancan for authorization
gem 'devise' # Use devise for authentication

# Bundle update installs 0.7.0 for some weird reason!
gem 'dotenv-rails' # Shim to load environment variables from .env into ENV in development.
gem 'friendly_id'

# Sitemap
gem 'sitemap_generator'

# Exception handling
gem 'newrelic_rpm'
gem 'oj'
gem 'rollbar'

# Internationalisation
gem 'i18n-tasks', '~> 1.1.2'
gem 'mobility', '~> 1.3.2'
gem 'mobility-actiontext', '~> 1.1.1'

# Background jobs
gem 'good_job'

# Spreadsheet parsing
# Switch to custom branch that incorporates some necessary bug fixes
gem 'roo', git: 'https://github.com/Energy-Sparks/roo.git', branch: 'bug-fix-branch'
gem 'roo-xls'

# Feature flags
gem 'flipper-active_record', '~> 1.5'
gem 'flipper-active_support_cache_store'
gem 'flipper-ui', '~> 1.5'

group :development, :test do
  gem 'better_html'
  gem 'bullet', require: false # use bullet to optimise queries
  gem 'debug'
  gem 'factory_bot_rails'
  gem 'foreman'
  gem 'guard-rspec', require: false
  gem 'guard-rubocop', require: false
  gem 'knapsack'
  gem 'rails-controller-testing'
  gem 'rspec-json_expectations'
  gem 'rspec-rails'
  gem 'ruby-prof' # used by analytics
  gem 'terminal-notifier', require: false
  gem 'terminal-notifier-guard', require: false
  gem 'webmock'
  gem 'wisper-rspec', require: false
end

group :development, :production do
  gem 'lookbook'
end

group :development do
  gem 'annotaterb'
  gem 'better_errors'
  gem 'binding_of_caller'
  gem 'brakeman'
  gem 'bundler-audit'
  gem 'erb_lint', require: false
  gem 'fasterer'
  gem 'listen' # listen for file changes - what's this used by?
  gem 'overcommit'
  gem 'rubocop'
  gem 'rubocop-capybara'
  gem 'rubocop-factory_bot'
  gem 'rubocop-performance'
  gem 'rubocop-rails'
  gem 'rubocop-rspec_rails'
  gem 'rubocop-view_component', require: false
  gem 'scout_apm'
  gem 'web-console'
end

group :test do
  gem 'capybara'
  gem 'capybara-email'
  gem 'compare-xml' # used by rspec html matcher in analytics
  gem 'reverse_markdown'
  gem 'selenium-webdriver'
  gem 'shoulda-matchers'
  gem 'show_me_the_cookies'
  gem 'simplecov', require: false, group: :test
  gem 'sqlite3'
  gem 'test-prof'
end
