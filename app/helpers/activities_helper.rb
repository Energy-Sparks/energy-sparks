# frozen_string_literal: true

module ActivitiesHelper
  # A single chevron for the filter sections. CSS rotates it between the open and
  # closed states so it looks like it is turning rather than swapping icons.
  def activities_filter_toggler
    fa_icon('chevron-down', class: 'fa-fw activities-filter-chevron')
  end

  # The age range for a single stage, e.g. "Ages 5–7".
  def learning_stage_age_range(learning_stage)
    ages = learning_stage_ages(learning_stage)
    return '' if ages.blank?

    t('activities.index.learning_stages.age_range', range: ages)
  end

  # The lowest and highest chosen stages, e.g. "KS1 - KS3". Stages selected
  # between the two ends are not listed.
  def selected_learning_stages_abbreviation_range(learning_stages)
    abbreviations = LearningStage.abbreviations(learning_stages)
    return '' if abbreviations.empty?
    return abbreviations.first if abbreviations.one?

    "#{abbreviations.first} - #{abbreviations.last}"
  end

  # The combined range for the chosen stages, e.g. "Ages 5–14" for KS1 + KS3.
  def selected_learning_stages_age_range(learning_stages)
    aged = learning_stages.select { |stage| stage.lower_age && stage.upper_age }
    return '' if aged.empty?

    lower = aged.map(&:lower_age).min
    upper = aged.map(&:upper_age).max
    t('activities.index.learning_stages.age_range', range: "#{lower}–#{upper}")
  end

  private

  def learning_stage_ages(learning_stage)
    return if learning_stage.lower_age.nil? || learning_stage.upper_age.nil?

    "#{learning_stage.lower_age}–#{learning_stage.upper_age}"
  end
end
