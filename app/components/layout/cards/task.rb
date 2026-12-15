# frozen_string_literal: true

module Layout
  module Cards
    class Task < LayoutComponent
      COUNTRIES = Enums::Country::ENUM_COUNTRY.keys.freeze
      STYLES = %i[regular list compact].freeze
      private_constant :COUNTRIES, :STYLES

      attr_reader :task, :country, :recommended, :style

      renders_one :image, lambda { |**kwargs|
        Elements::ImageComponent.new(fit: false, rounded: false, **kwargs)
      }
      renders_one :header, lambda { |**kwargs|
        Elements::HeaderComponent.new(**merge_classes('pt-0 pb-0', kwargs), level: 6)
      }
      renders_one :summary, lambda { |**kwargs|
        Elements::TagComponent.new(:div, **merge_classes('pt-2 pb-4 small', kwargs))
      }
      def initialize(task:, country: :england, show_summary: false, recommended: false, # rubocop:disable Metrics/ParameterLists
                     quick_preview: false, style: :regular, hide_tags: false, **_kwargs)
        super
        @task = task
        @country = country.to_s.downcase.to_sym
        @show_summary = show_summary
        @recommended = recommended
        @quick_preview = quick_preview
        @style = style.to_sym
        @hide_tags = hide_tags
        validate_inclusion country: @country, in: COUNTRIES
        validate_inclusion style: @style, in: STYLES
      end

      def before_render
        with_image(src: cdn_link_url(task.t_attached_or_default(:image, placeholder: 'placeholder300x200.png')),
                   classes: image_classes)
        with_header(title: task.name, classes: header_classes)
        with_summary { task.summary } if show_summary? && task.summary.present?
      end

      def image_classes
        fit = compact_view? ? 'object-fit-contain' : 'object-fit-cover'
        shape = list_view? || compact_view? ? 'rounded' : 'rounded-top-3 border-top border-start border-end'
        class_names('card-img-top bg-white', fit, shape)
      end

      def header_classes
        class_names(list_view? ? 'mb-0' : 'mb-2', ('align-self-center' if compact_view?))
      end

      def activity_type? = task.is_a?(ActivityType)

      def show_summary? = @show_summary

      def quick_preview? = @quick_preview
      def list_view? = style == :list
      def compact_view? = style == :compact
      def hide_tags? = @hide_tags

      def preview_trigger_id = "task-preview-#{task.public_type}-#{task.id}"

      def preview_modal_id = "#{preview_trigger_id}-modal"

      def preview_stages
        return [] unless activity_type?

        learning_stages.map do |stage|
          [stage.name, helpers.learning_stage_age_range(stage)].compact_blank.join(' · ')
        end
      end

      def preview_subjects = activity_type? ? subject_areas.map(&:name) : []
      def preview_durations = activity_type? ? durations.map(&:name) : []
      def preview_topics = activity_type? ? task.topics.by_name.map(&:name) : []
      def preview_aims = activity_type? ? task.aims.by_name.map(&:name) : []
      def preview_focuses = activity_type? ? [] : task.focuses.by_name.map(&:name)

      def preview_programmes
        task.programme_types_todo.by_title.to_a.uniq.map do |programme|
          [programme, programme.activity_type_tasks.distinct.count,
           programme.intervention_type_tasks.distinct.count]
        end
      end

      def primary_tags
        @primary_tags ||= activity_type? ? subject_areas.map(&:name) : action_tags
      end

      def secondary_tags
        @secondary_tags ||= activity_type? ? learning_stage_tag_labels : []
      end

      private

      # Actions are classified by focus; fall back to the group only if an
      # action has no focus labels.
      def action_tags
        focuses = task.focuses.by_name.map(&:name)
        focuses.any? ? focuses : [task.category.name]
      end

      def learning_stages
        @learning_stages ||= task.learning_stages
                                 .select { |stage| stage.country == country.to_s }
                                 .sort_by { |stage| [stage.position, stage.name] }
      end

      def subject_areas
        @subject_areas ||= task.subject_areas
                               .select { |area| area.country == country.to_s }
                               .sort_by(&:name)
      end

      def learning_stage_tag_labels = learning_stages.map(&:abbreviation)

      def durations
        @durations ||= task.durations.sort_by do |duration|
          [duration.position.nil? ? 1 : 0, duration.position || 0, duration.name]
        end
      end

      def duration_label
        return durations.first.name if durations.one?

        from = durations.first.short_name
        to = durations.last.short_name
        return t('activity_types.duration_about_an_hour') if from == to

        t('activity_types.duration_range', from:, to:)
      end
    end
  end
end
