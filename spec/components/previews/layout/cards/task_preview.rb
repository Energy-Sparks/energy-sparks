# frozen_string_literal: true

module Layout
  module Cards
    class TaskPreview < ViewComponent::Preview
      # @param task_type select { choices: [activity_type, intervention_type] }
      # @param country select { choices: [england, scotland, wales] }
      # @param show_summary toggle
      # @param recommended toggle
      def default(task_type: 'activity_type', country: 'england', show_summary: false,
                  recommended: false)
        task = if task_type == 'intervention_type'
                 InterventionType.active.sample
               else
                 ActivityType.active.sample
               end

        render(Layout::Cards::Task.new(task: task, country: country, show_summary: show_summary,
                                       recommended: recommended))
      end

      # A 4x3 tiled preview of activity and action cards using the grid.
      def tiled
        tasks = ActivityType.active.to_a.sample(8) + InterventionType.active.to_a.sample(4)

        render Layout::GridComponent.new(
          id: 'tasks-preview',
          cols: 4,
          classes: 'pb-4',
          cell_classes: 'mb-4',
          component_classes: 'h-100'
        ) do |grid|
          tasks.each do |task|
            grid.with_cell(column_classes: 'col-3', cell_classes: 'mb-4 h-100') do
              render Layout::Cards::Task.new(task: task, country: :england, show_summary: false)
            end
          end
        end
      end
    end
  end
end
