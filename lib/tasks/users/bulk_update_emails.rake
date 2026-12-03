# frozen_string_literal: true

namespace :users do
  desc 'Bulk update pasted user emails; pass reverse to reverse the column order'
  task :bulk_update_emails, [:reverse] => :environment do |_task, args|
    abort 'Invalid reverse option: use reverse.' unless [nil, 'reverse'].include?(args[:reverse])

    reverse = args[:reverse] == 'reverse'
    puts 'Paste two tab-separated columns: old email then new email.'
    puts 'Reverse mode: looking up the second column and updating it to the first.' if reverse
    puts 'Finish with Ctrl-D on a new line.'
    changes = {}
    User.transaction do
      $stdin.read.each_line(chomp: true) do |line|
        emails = line.split("\t", 2).grep(URI::MailTo::EMAIL_REGEXP)
        next unless emails.length == 2

        emails.reverse! if reverse
        email, new_email = emails.map(&:downcase)
        user = User.find_by(email:)
        next unless user

        user.update!(email: new_email)
        user.contacts.find_each { |contact| contact.update!(email_address: new_email) }
        changes[email] = new_email
      end
    end
    pp changes
  end
end
