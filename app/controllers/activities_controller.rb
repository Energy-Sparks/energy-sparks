# frozen_string_literal: true

class ActivitiesController < ApplicationController
  include Pagy::Method

  SORTS = %w[name_asc name_desc score_desc score_asc].freeze
  COUNTRIES = Enums::Country::ENUM_COUNTRY.keys.map(&:to_s).freeze
  LAYOUTS = %w[full compact hybrid white].freeze
  PER_PAGE = 24

  before_action :enable_bootstrap5
  before_action :enable_feature
  before_action :set_breadcrumbs

  skip_before_action :authenticate_user!, only: [:index]

  def index
    set_filters
    set_tasks
    render @filter_state.layout unless @filter_state.layout == 'full'
  end

  private

  # Paginated in the compact layout, all on one page in the full prototype view
  def set_tasks
    @tasks = sort_tasks(filtered_tasks)
    @pagy, @tasks = pagy(@tasks, limit: PER_PAGE) if @filter_state.compact? || @filter_state.layout == 'hybrid'
  end

  # The whole filter state, so the view and every generated path agree
  def set_filters # rubocop:disable Metrics/AbcSize
    @task_type = params[:task_type] == 'action' ? 'action' : 'activity'
    @sort = SORTS.include?(params[:sort]) ? params[:sort] : 'name_asc'
    @country = selected_country
    @layout = LAYOUTS.include?(params[:layout]) ? params[:layout] : 'hybrid'
    @filter_state = Activities::FilterState.from_params(
      params, task_type: @task_type, sort: @sort, country: @country, layout: @layout
    )
    @view_by = @filter_state.view_by
    @options = @filter_state.options
  end

  def activity?
    @task_type == 'activity'
  end

  def selected_learning_stages = @filter_state.selected_learning_stages
  def selected_durations = @filter_state.selected_durations
  def selected_subjects = @filter_state.selected_subjects

  def filtered_tasks # rubocop:disable Metrics/AbcSize
    tasks = activity? ? ActivityType.active_and_not_custom : InterventionType.active_and_not_custom
    tasks = tasks.search(query: @filter_state.search, locale: I18n.locale) if @filter_state.search.present?
    tasks = tasks.includes(*task_includes)
    tasks = tasks.for_learning_stages(selected_learning_stages) if selected_learning_stages.any?
    tasks = @filter_state.label_groups.reduce(tasks) { |scope, group| scope.for_labels(group) }
    tasks = tasks.for_labels(selected_durations) if selected_durations.any?
    tasks = tasks.for_subject_areas(selected_subjects) if selected_subjects.any?
    tasks
  end

  def sort_tasks(tasks)
    case @sort
    when 'name_desc' then tasks.reorder(Arel.sql('LOWER(name) DESC'))
    when 'score_desc' then tasks.reorder(score: :desc).order(Arel.sql('LOWER(name) ASC'))
    when 'score_asc' then tasks.reorder(score: :asc).order(Arel.sql('LOWER(name) ASC'))
    else tasks.reorder(Arel.sql('LOWER(name) ASC'))
    end
  end

  def task_includes
    if @task_type == 'action'
      return [{ image_en_attachment: :blob, image_cy_attachment: :blob }, :intervention_type_group]
    end

    [{ image_en_attachment: :blob, image_cy_attachment: :blob },
     :subject_areas, :learning_stages, :durations, :topics, :aims]
  end

  def selected_country
    candidates = [
      params[:country],
      current_user_school&.country,
      current_user_default_school_group&.default_country,
      ('wales' if I18n.locale == :cy)
    ]
    candidates.map(&:to_s).find { |country| COUNTRIES.include?(country) } || 'england'
  end

  # Stages belong to a country, so a stage selection is meaningless once the
  # country changes. FilterOptions already drops stages that are not offered,
  # which covers a stale query parameter.

  # Every filter link and form is derived from the current state with one key
  # changed, so no control can drop another filter.
  def activities_filter_path(**overrides)
    activities_path(**@filter_state.to_params(**overrides))
  end
  helper_method :activities_filter_path

  def explore_toggle_path(kind, option)
    activities_filter_path(**@filter_state.toggle_params(kind, option))
  end
  helper_method :explore_toggle_path

  def learning_stage_toggled_path(learning_stage)
    activities_filter_path(**@filter_state.toggle_params(:learning_stages, learning_stage))
  end
  helper_method :learning_stage_toggled_path

  def clear_filter_path(*kinds)
    activities_filter_path(**@filter_state.cleared_params(*kinds))
  end
  helper_method :clear_filter_path

  # Switching view starts from a clean state: only the layout and task type are
  # kept, so no filter carries over.
  def layout_path(layout)
    activities_path(layout:, task_type: @filter_state.task_type)
  end
  helper_method :layout_path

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
