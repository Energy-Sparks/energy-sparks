# frozen_string_literal: true

module Task
  extend ActiveSupport::Concern

  included do
    has_many :todos, as: :task, inverse_of: :task, dependent: :destroy
    has_many :programme_types_todo, through: :todos, source: :assignable, source_type: 'ProgrammeType'
    has_many :audits_todo, through: :todos, source: :assignable, source_type: 'Audit'

    has_many :label_items, class_name: 'Task::LabelItem', as: :task, inverse_of: :task, dependent: :destroy
    has_many :labels, through: :label_items, source: :label
    delegate :label_types, to: :class
  end

  class_methods do
    def label_types(*types)
      return @label_types ||= [] if types.empty?

      @label_types = types.map(&:to_s)
      @label_types.each do |type|
        has_many type.pluralize.to_sym, -> { where(label_type: type) }, through: :label_items, source: :label
      end
    end

    # Matches tasks carrying any of the given labels (topics, aims, focus, durations)
    def for_labels(labels)
      where(id: Task::LabelItem
                .where(task_type: name, label_id: labels.map(&:id))
                .select(:task_id))
    end
  end

  # Return the point score for an observation for this recordable
  # This method centralises the logic for awarding points based on:
  # - Whether the observation occurs in a past, the current or a future academic year
  # - Whether it exceeds the maximum allowed frequency
  # - Whether bonus points (e.g. for images) apply
  #
  # Including classes must define a `score` method or attribute.
  #
  # @param observation [Observation] the observation to evaluate (may be new or persisted)
  # @return [Integer] the total points to award, or `0` if ineligible.
  #
  def calculate_points(observation)
    # no points for previous academic year recordings
    return 0 if observation.in_previous_academic_year?

    # add one to existing count if observation has zero points or academic year changed (includes being a new recording)
    # this is because it will be counted towards the maximum frequency once points are awarded
    not_counted_yet = observation.points.to_i.zero? || observation.academic_year_changed? ? 1 : 0

    # Prevent awarding points if frequency limit for the academic year is exceeded
    return 0 if (count_existing_for_academic_year(observation.school,
                                                  observation.academic_year) + not_counted_yet) > maximum_frequency

    # Return base points plus bonus points for any images
    points + observation.available_bonus_points
  end

  def points
    score || 0
  end

  # Used at the frontend to display if maximum recordings to receive points have been made this academic year
  def exceeded_maximum_in_year?(school, date = Time.zone.today)
    academic_year = school.academic_year_for(date)
    return false unless academic_year&.current?

    count_existing_for_academic_year(school, academic_year) >= maximum_frequency
  end

  # Implement in including class. Should return number of existing recordings
  # with points for this recordable in the given academic year
  def count_existing_for_academic_year(_school, _academic_year)
    nil
  end

  # Publically we refer to ActivityType as activity and InterventionType as action
  def public_type
    raise NoMethodError, 'Implement in including class!'
  end

  def category
    raise NoMethodError, 'Implement in including class!'
  end
end
