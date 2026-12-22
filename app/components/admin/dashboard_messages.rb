# frozen_string_literal: true

module Admin
  class DashboardMessages < ApplicationComponent
    STYLES = %i[full icon].freeze

    def initialize(messageable:, style: :full, **)
      super(**)
      @messageable = messageable
      validate_inclusion(style:, in: STYLES)
      @style = style
    end

    def render?
      current_user&.admin?
    end

    private

    def dashboard_message_icon
      who = @messageable.is_a?(SchoolGroup) ? 'schools in this group' : 'school'

      if @messageable.dashboard_messages.any?
        title = 'Dashboard messages are shown for '
        title += who
        tag.span class: 'badge text-bg-info', data: { toggle: 'tooltip', bs_toggle: 'tooltip' },
                 title: title do
          fa_icon(:info)
        end
      else
        title = 'Dashboard message is not set for '
        title += who
        tag.span class: 'badge bg-grey-light', title: title.to_s do
          fa_icon(:info)
        end
      end
    end
  end
end
