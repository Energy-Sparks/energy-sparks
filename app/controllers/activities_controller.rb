# frozen_string_literal: true

class ActivitiesController < ApplicationController
  SORTS = %w[name_asc name_desc score_desc score_asc].freeze

  before_action :enable_bootstrap5
  before_action :enable_feature
  before_action :set_breadcrumbs

  skip_before_action :authenticate_user!, only: [:index]

  def index
    @task_type = params[:task_type] == 'action' ? 'action' : 'activity'
    @sort = SORTS.include?(params[:sort]) ? params[:sort] : 'name_asc'
    @tasks = sorted_tasks
    @recommendation_reasons = recommendation_reasons
  end

  private

  def recommendation_reasons
    return {} unless current_user_school

    recommendations = recommendation_class.new(current_user_school)
    recent = recommendations.based_on_recent_activity
    energy = recommendations.based_on_energy_use

    recent.to_h { |task| [task.id, :recent_activity] }
          .merge(energy.to_h { |task| [task.id, :energy_usage] })
  end

  def recommendation_class
    @task_type == 'action' ? Recommendations::Actions : Recommendations::Activities
  end

  def sorted_tasks
    tasks = @task_type == 'action' ? InterventionType.active_and_not_custom : ActivityType.active_and_not_custom

    case @sort
    when 'name_desc' then tasks.order(name: :desc)
    when 'score_desc' then tasks.order(score: :desc).order(name: :asc)
    when 'score_asc' then tasks.order(score: :asc).order(name: :asc)
    else tasks.order(name: :asc)
    end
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
