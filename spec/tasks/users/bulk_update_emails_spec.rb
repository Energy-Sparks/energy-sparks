# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'users:bulk_update_emails' do # rubocop:disable RSpec/DescribeClass
  include_context 'with a task'

  let(:changes) { { 'first@example.com' => 'first.new@example.com', 'second@example.com' => 'second.new@example.com' } }
  let!(:first_user) { create(:user, email: changes.keys.first) }
  let!(:second_user) { create(:user, email: changes.keys.last) }

  [nil, 'reverse'].each do |direction|
    context "when the direction is #{direction ? :reversed : :default}" do
      let(:changes) { direction ? super().invert : super() }
      let(:rows) do
        spreadsheet_changes = direction ? changes.invert : changes
        spreadsheet_changes.map { |old_email, new_email| "#{old_email.upcase}\t#{new_email.capitalize}\n" }.join
      end

      it 'updates matching users, ignoring unmatched and incomplete rows' do
        allow($stdin).to receive(:read).and_return("#{rows}missing@example.com\tmissing.new@example.com\n\nignored\n")

        expect { task.invoke(*Array(direction)) }.to output(a_string_including(PP.pp(changes, +''))).to_stdout
        expect([first_user.reload.email, second_user.reload.email]).to eq(changes.values)
      end
    end
  end

  context 'when an update fails' do
    # The task needs its own transaction to verify rollback, not the fixture transaction.
    self.use_transactional_tests = false

    after { User.where(id: [first_user.id, second_user.id]).delete_all }

    it 'rolls back earlier updates when a later email is already in use' do
      conflicting_rows = changes.keys.map { |email| "#{email}\t#{changes.values.first}\n" }.join
      allow($stdin).to receive(:read).and_return(conflicting_rows)

      expect { expect { task.invoke }.to raise_error(ActiveRecord::RecordInvalid) }.to output.to_stdout

      expect([first_user.reload.email, second_user.reload.email]).to eq(changes.keys)
    end
  end
end
