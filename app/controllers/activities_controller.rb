# frozen_string_literal: true

class ActivitiesController < ApplicationController
  SORTS = %w[name_asc name_desc score_desc score_asc].freeze
  COUNTRIES = Enums::Country::ENUM_COUNTRY.keys.map(&:to_s).freeze

  before_action :enable_bootstrap5
  before_action :enable_feature
  before_action :set_breadcrumbs

  skip_before_action :authenticate_user!, only: [:index]

  def index
    @task_type = params[:task_type] == 'action' ? 'action' : 'activity'
    @sort = SORTS.include?(params[:sort]) ? params[:sort] : 'name_asc'
    @country = selected_country
    @tasks = sorted_tasks
  end

  private

  def selected_country
    candidates = [
      params[:country],
      current_user_school&.country,
      current_user_default_school_group&.default_country,
      ('wales' if I18n.locale == :cy)
    ]
    candidates.map(&:to_s).find { |country| COUNTRIES.include?(country) } || 'england'
  end

  # Keeps task type, sort and country in the URL so a filter choice is not lost
  # when switching between activities and actions.
  def activities_filter_path(**overrides)
    activities_path(task_type: @task_type, sort: @sort, country: @country, **overrides)
  end
  helper_method :activities_filter_path

  def sorted_tasks
    tasks = @task_type == 'action' ? InterventionType.active_and_not_custom : ActivityType.active_and_not_custom
    tasks = tasks.includes(*task_includes)

    case @sort
    when 'name_desc' then tasks.order(name: :desc)
    when 'score_desc' then tasks.order(score: :desc).order(name: :asc)
    when 'score_asc' then tasks.order(score: :asc).order(name: :asc)
    else tasks.to_a.sort_by { |task| task.name.downcase }
    end
  end

  def task_includes
    if @task_type == 'action'
      return [{ image_en_attachment: :blob, image_cy_attachment: :blob }, :intervention_type_group]
    end

    [{ image_en_attachment: :blob, image_cy_attachment: :blob },
     :subject_areas, :learning_stages, :durations]
  end

  def enable_feature
    redirect_to root_path unless Flipper.enabled?(:activities_index, current_user)
  end

  def set_breadcrumbs
    @breadcrumbs = [
      { name: t('activities.index.activities_and_actions'), href: activities_path },
      { name: 'Discover' }
    ].compact
  end
end
