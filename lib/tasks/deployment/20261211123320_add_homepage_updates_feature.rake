# frozen_string_literal: true

namespace :after_party do
  desc 'Deployment task: add_homepage_updates_feature'
  task add_homepage_updates_feature: :environment do
    puts "Running deploy task 'add_homepage_updates_feature'"

    Flipper.add(:homepage_updates)

    # Update task as completed.  If you remove the line below, the task will
    # run with every deploy (or every time you call after_party:run).
    AfterParty::TaskRecord
      .create version: AfterParty::TaskRecorder.new(__FILE__).timestamp
  end
end
