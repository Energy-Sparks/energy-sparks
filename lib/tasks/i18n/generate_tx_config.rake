# frozen_string_literal: true

namespace :i18n do
  desc 'Generate Transifex config, optionally using only the test file'
  task :generate_tx_config, %i[dir test] => :environment do |_t, args|
    args.with_defaults(dir: Rails.root.join('.tx'))
    dest = args.dir
    test = ActiveModel::Type::Boolean.new.cast(args.test)
    project = test ? 'es-development' : 'energy-sparks'
    yaml = Dir['**/*.yml', base: Rails.root.join('config/locales')].reject { |f| f.match(/^cy/) }.sort
    yaml = ['analytics/dates.yml'] if test
    FileUtils.mkdir_p(dest)
    File.open(File.join(dest, 'config'), 'w') do |f|
      f.puts '[main]'
      f.puts 'host = https://www.transifex.com'
      f.puts
<<<<<<< HEAD
      yaml = Dir["**/*.yml", base: Rails.root.join("config", "locales", "en")].sort
=======
>>>>>>> 20261210-transifex
      yaml.each do |yml|
        slug = yml.gsub(%r{\.|/}, '-')
        f.puts "[o:energy-sparks:p:#{project}:r:#{slug}]"
        f.puts "file_filter  = config/locales/<lang>/#{yml}"
        f.puts "source_file  = config/locales/en/#{yml}"
        f.puts 'source_lang  = en'
        f.puts 'type         = YML'
        f.puts 'minimum_perc = 100'
        f.puts
      end
    end
  end
end
