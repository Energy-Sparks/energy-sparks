# frozen_string_literal: true

namespace :after_party do
  desc 'Deployment task: disable_users_with_only_inactive_schools'
  task disable_users_with_only_inactive_schools: :environment do
    puts "Running deploy task 'disable_users_with_only_inactive_schools'"

    User.active.includes(:school, :cluster_schools).find_each do |user|
      schools = [user.school, *user.cluster_schools.to_a].compact.uniq
      next if schools.empty? || schools.any?(&:active?)

      puts "Disabling user #{user.id} with only archived or removed schools"
      user.disable!
    end

    # Update task as completed.  If you remove the line below, the task will
    # run with every deploy (or every time you call after_party:run).
    AfterParty::TaskRecord.create version: AfterParty::TaskRecorder.new(__FILE__).timestamp
  end
end
