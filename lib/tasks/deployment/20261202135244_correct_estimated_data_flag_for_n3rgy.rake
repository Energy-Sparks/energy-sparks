# frozen_string_literal: true

namespace :after_party do
  desc 'Deployment task: correct_estimated_data_flag_for_n3rgy'
  task correct_estimated_data_flag_for_n3rgy: :environment do
    puts "Running deploy task 'correct_estimated_data_flag_for_n3rgy'"

    config = AmrDataFeedConfig.find_by(identifier: 'n3rgy-api')
    # rubocop:disable-next Rails/SkipsModelValidations
    AmrDataFeedReading.where(amr_data_feed_config: config, estimated: true).update_all(estimated: false) if config

    # Update task as completed.  If you remove the line below, the task will
    # run with every deploy (or every time you call after_party:run).
    AfterParty::TaskRecord
      .create version: AfterParty::TaskRecorder.new(__FILE__).timestamp
  end
end
