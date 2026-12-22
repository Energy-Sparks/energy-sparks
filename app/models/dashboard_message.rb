# == Schema Information
#
# Table name: dashboard_messages
#
#  id               :bigint(8)        not null, primary key
#  message          :text
#  messageable_type :string
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  messageable_id   :bigint(8)
#
class DashboardMessage < ApplicationRecord
  belongs_to :messageable, polymorphic: true

  validates :message, presence: true

  def self.add_or_insert_message!(messageable, message)
    return if messageable.dashboard_messages.where(message:).any?
    DashboardMessage.create!(messageable: messageable, message: message)
  end

  def self.delete_or_remove_message!(messageable, message)
    messageable.dashboard_messages.each do |dashboard_message|
      if dashboard_message.message == message
        dashboard_message.destroy!
      else
        updated = dashboard_message.message.gsub("#{message} ", '')
        dashboard_message.update!(message: updated)
      end
    end
  end
end
