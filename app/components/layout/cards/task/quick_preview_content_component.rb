# frozen_string_literal: true

module Layout
  module Cards
    class Task
      class QuickPreviewContentComponent < ViewComponent::Base
        attr_reader :task, :country, :stages, :subjects, :durations, :topics, :aims,
                    :focuses, :programmes

        def initialize(task:, country:, stages:, subjects:, durations:, topics:, aims:, # rubocop:disable Metrics/ParameterLists
                       focuses:, programmes:)
          super()
          @task = task
          @country = country
          @stages = stages
          @subjects = subjects
          @durations = durations
          @topics = topics
          @aims = aims
          @focuses = focuses
          @programmes = programmes
        end

        def preview_icon_classes
          task.public_type == :activity ? 'text-yellow-medium' : 'text-blue-bright'
        end
      end
    end
  end
end
