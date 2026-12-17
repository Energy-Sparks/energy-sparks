# frozen_string_literal: true

namespace :after_party do
  desc 'Deployment task: remove_enrol_page_updates_feature'
  task remove_enrol_page_updates_feature: :environment do
    puts "Running deploy task 'remove_enrol_page_updates_feature'"

    Flipper.remove(:enrol_page_updates)

    # Update task as completed.  If you remove the line below, the task will
    # run with every deploy (or every time you call after_party:run).
    AfterParty::TaskRecord
      .create version: AfterParty::TaskRecorder.new(__FILE__).timestamp
  end
end
