# frozen_string_literal: true

module Layout
  module Cards
    class TaskPreview < ViewComponent::Preview
      # @param task_type select { choices: [activity_type, intervention_type] }
      # @param country select { choices: [england, scotland, wales] }
      # @param style select { choices: [regular, list, compact] }
      # @param show_summary toggle
      # @param recommended toggle
      # @param show_tags toggle
      def default(task_type: 'activity_type', country: 'england', style: 'regular', # rubocop:disable Metrics/ParameterLists
                  show_summary: false, recommended: false, show_tags: false)
        tasks = if task_type == 'intervention_type'
                  InterventionType.active.sample(4)
                else
                  ActivityType.active.sample(4)
                end

        render_tasks(
          tasks,
          country: country,
          style: style,
          show_summary: show_summary,
          recommended: recommended,
          show_tags: show_tags
        )
      end

      private

      def render_tasks(tasks, country:, style:, show_summary: false, recommended: false, # rubocop:disable Metrics/ParameterLists
                       show_tags: false)
        list_view = style.to_s == 'list'
        render Layout::GridComponent.new(
          id: 'tasks-preview',
          cols: list_view ? 1 : 4,
          classes: 'bg-grey-pale p-4',
          cell_classes: list_view ? 'mb-2' : 'mb-4',
          component_classes: 'h-100'
        ) do |grid|
          tasks.each do |task|
            grid.with_task_card(
              task: task, country: country, style: style.to_sym, show_summary: show_summary,
              recommended: recommended, hide_tags: !show_tags,
              column_classes: list_view ? 'col-12' : 'col-3',
              cell_classes: list_view ? 'mb-2' : 'mb-4'
            )
          end
        end
      end
    end
  end
end
