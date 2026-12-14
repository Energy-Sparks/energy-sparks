# frozen_string_literal: true

# The filter state for the activities discovery page, and the parameters that
# change it. Filters live entirely in the query string, so every path is derived
# from the current state with one key overridden.
module Activities
  class FilterState # rubocop:disable Metrics/ClassLength
    attr_reader :task_type, :sort, :country, :view_by, :options, :selections, :layout, :search,
                :view_style

    def initialize(task_type:, sort:, country:, view_by:, options:, selections:, layout: 'hybrid', # rubocop:disable Metrics/ParameterLists
                   search: '', view_style: 'grid')
      @task_type = task_type
      @sort = sort
      @country = country
      @view_by = view_by
      @options = options
      @selections = selections
      @layout = layout
      @search = search
      @view_style = view_style
    end

    # Builds the whole state from request parameters, so the controller only has
    # to ask for it. Options are resolved here too, since which options are
    # offered depends on the country and task type.
    def self.from_params(params, country:, task_type:, sort:, layout:)
      params = changed_label_params(params)
      params = compact_label_params(params) if layout == 'compact'
      options = FilterOptions.new(task_type:, country:, params:)
      view_by = options.resolve_view_by(params[:view_by])
      view_style = %w[grid compact list].include?(params[:view_style].to_s) ? params[:view_style].to_s : 'grid'
      new(
        task_type:, sort:, country:, view_by:, layout:, options:,
        search: params[:search].to_s.strip, view_style:,
        selections: selections_for(options)
      )
    end

    def self.selections_for(options)
      {
        learning_stages: options.selected_learning_stages,
        topics: options.selected_topics,
        aims: options.selected_aims,
        focuses: options.selected_focuses,
        durations: options.selected_durations,
        subjects: options.selected_subjects
      }
    end
    private_class_method :selections_for

    # The compact dropdowns send the kind they changed, so choosing a topic can
    # clear the aim and choosing an aim can clear the topic. Clearing a list
    # (an empty value) leaves the other kind alone.
    def self.changed_label_params(params)
      changed = params[:label_changed].to_s
      return params unless %w[topic aim].include?(changed)
      return params if Array(params[changed]).compact_blank.empty?

      params.except(changed == 'topic' ? 'aim' : 'topic')
    end
    private_class_method :changed_label_params

    # The compact layout shows at most one label, whichever list the full view
    # was showing, so a URL carrying both is reduced here.
    def self.compact_label_params(params)
      return params unless Array(params[:topic]).compact_blank.any?
      return params if Array(params[:aim]).compact_blank.empty?

      params.except(params[:view_by] == 'aim' ? 'topic' : 'aim')
    end
    private_class_method :compact_label_params

    def activity? = task_type == 'activity'
    def list_view? = view_style == 'list'
    def compact_view? = view_style == 'compact'
    def compact? = layout == 'compact'

    # The lists the sidebar can switch between: topic/aim, or focus
    def view_by_choices = options.choices

    # The selected options, as opposed to those available in the sidebar
    def selected_learning_stages = selections[:learning_stages]
    def selected_topics = selections[:topics]
    def selected_aims = selections[:aims]
    def selected_focuses = selections[:focuses]

    # The full, white and compact layouts show one label at a time
    def selected_topic = selected_topics.first
    def selected_aim = selected_aims.first
    def selected_focus = selected_focuses.first
    def selected_durations = selections[:durations]
    def selected_subjects = selections[:subjects]

    # The label dimensions that combine with AND, each ORed within itself
    def label_groups = [selected_topics, selected_aims, selected_focuses].reject(&:empty?)

    # The label shown by the full layout, which switches lists
    def selected_label
      { 'topic' => selected_topic, 'aim' => selected_aim, 'focus' => selected_focus }[view_by]
    end

    def any_selected?
      search.present? || selected_learning_stages.any? || selected_topics.any? ||
        selected_aims.any? || selected_focuses.any? || selected_durations.any? ||
        selected_subjects.any?
    end

    # The filters behind the "More filters" button: duration and subject, which
    # are the only filters not shown in the band
    def refine_filter_count
      selected_durations.size + selected_subjects.size
    end

    def to_params(**overrides) # rubocop:disable Metrics/AbcSize
      params = {
        task_type:,
        sort:,
        country:,
        view_by:,
        layout:,
        view_style:,
        learning_stages: selected_learning_stages.map(&:id),
        duration: selected_durations.map(&:id),
        subject: selected_subjects.map(&:id)
      }.merge(label_params)
      params[:search] = search if search.present?
      params.merge(overrides.symbolize_keys)
    end

    def toggle_params(kind, option)
      current = Array(to_params[kind]).map(&:to_i)
      remaining = current.include?(option.id) ? current - [option.id] : current + [option.id]
      { kind => remaining }
    end

    def cleared_params(*kinds)
      { **kinds.index_with { [] }, topic: [], aim: [], focus: [], search: '' }
    end

    private

    def label_params
      {
        topic: selected_topics.map(&:id),
        aim: selected_aims.map(&:id),
        focus: selected_focuses.map(&:id)
      }
    end
  end
end
