# frozen_string_literal: true

module Admin
  class DashboardMessagesPreview < ViewComponent::Preview
    def default
      render Admin::DashboardMessages.new(
        messageable: DashboardMessage.all.sample.messageable,
        current_user: User.admin.first
      )
    end

    def icon
      render Admin::DashboardMessages.new(
        messageable: DashboardMessage.all.sample.messageable,
        current_user: User.admin.first,
        style: :icon
      )
    end
  end
end
