# frozen_string_literal: true

module Layout
  module Cards
    class TaskPreview < ViewComponent::Preview
      # @param task_type select { choices: [activity_type, intervention_type] }
      # @param country select { choices: [england, scotland, wales] }
      # @param show_summary toggle
      # @param recommendation_reason select { choices: [none, energy_usage, recent_activity] }
      def default(task_type: 'activity_type', country: 'england', show_summary: false,
                  recommendation_reason: 'none')
        task = if task_type == 'intervention_type'
                 InterventionType.active.sample
               else
                 ActivityType.active.sample
               end
        recommendation_reason = nil if recommendation_reason == 'none'

        render(Layout::Cards::Task.new(task: task, country: country, show_summary: show_summary,
                                       recommendation_reason: recommendation_reason&.to_sym))
      end
    end
  end
end
