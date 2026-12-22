# frozen_string_literal: true

class ReviseDashboardMessages < ActiveRecord::Migration[8.1]
  def change
    remove_index :dashboard_messages,
                 column: %i[messageable_type messageable_id],
                 unique: true,
                 name: 'index_dashboard_messages_on_messageable_type_and_messageable_id'
  end
end
