# frozen_string_literal: true

# The options the activities discovery page can filter by, and which of the
# requested ones are currently selected. Only options available for the current
# country and task type count, so a stale query parameter cannot filter results.
module Activities
  class FilterOptions
    # Activities can be browsed by topic or aim; actions by focus
    VIEW_BY = { 'activity' => %w[topic aim], 'action' => %w[focus] }.freeze

    # Activities carry topics, aims, durations and subjects; actions carry focus
    def initialize(task_type:, country:, params:)
      @activity = task_type == 'activity'
      @country = country
      @params = params
      @requested = {}
    end

    def learning_stages
      @learning_stages ||= available_for_activities { LearningStage.for_country(@country).by_position }
    end

    def topics
      @topics ||= available_for_activities { Task::Label.of_type(:topic).by_name }
    end

    def aims
      @aims ||= available_for_activities { Task::Label.of_type(:aim).by_name }
    end

    def durations
      @durations ||= available_for_activities { Task::Label.of_type(:duration).by_position }
    end

    def subjects
      @subjects ||= available_for_activities { Activities::SubjectArea.for_country(@country).by_name }
    end

    def focuses
      @focuses ||= available_for_actions { Task::Label.of_type(:focus).by_name }
    end

    # The lists offered for the current task type
    def choices
      VIEW_BY.fetch(@activity ? 'activity' : 'action')
    end

    # A stale or missing view_by falls back to the first list that is offered
    def resolve_view_by(requested)
      choices.include?(requested) ? requested : choices.first
    end

    # The labels of the list being shown, which is topic, aim or focus
    def options_for(view_by)
      case view_by.to_s
      when 'topic' then topics
      when 'aim' then aims
      when 'focus' then focuses
      else []
      end
    end

    def selected_label(view_by)
      case view_by.to_s
      when 'topic' then selected_topics.first
      when 'aim' then selected_aims.first
      when 'focus' then selected_focuses.first
      end
    end

    def selected_topics = selected(:topic, topics)
    def selected_aims = selected(:aim, aims)
    def selected_focuses = selected(:focus, focuses)

    def selected_learning_stages = selected(:learning_stages, learning_stages)
    def selected_durations = selected(:duration, durations)
    def selected_subjects = selected(:subject, subjects)

    private

    def available_for_activities
      return [] unless @activity

      yield.to_a
    end

    def available_for_actions
      return [] if @activity

      yield.to_a
    end

    def selected(kind, options)
      options.select { |option| requested(kind).include?(option.id.to_s) }
    end

    def requested(kind)
      @requested[kind] ||= Array(@params[kind]).map(&:to_s).compact_blank
    end
  end
end
