# frozen_string_literal: true

module Layout
  module Cards
    class Task < LayoutComponent
      COUNTRIES = Enums::Country::ENUM_COUNTRY.keys.freeze
      private_constant :COUNTRIES

      attr_reader :task, :country, :recommendation_reason

      renders_one :image, lambda { |**kwargs|
        Elements::ImageComponent.new(
          fit: false, rounded: false,
          **merge_classes('card-img-top bg-white object-fit-cover rounded-top-3 border-top border-start border-end',
                          kwargs)
        )
      }
      renders_one :header, lambda { |**kwargs|
        Elements::HeaderComponent.new(**merge_classes('pt-0 pb-0', kwargs), level: 6)
      }
      renders_one :summary, lambda { |**kwargs|
        Elements::TagComponent.new(:div, **merge_classes('pt-2 pb-4 small', kwargs))
      }
      def initialize(task:, country: :england, show_summary: false, recommendation_reason: nil, **_kwargs)
        super
        @task = task
        @country = country.to_s.downcase.to_sym
        @show_summary = show_summary
        @recommendation_reason = recommendation_reason&.to_sym
        validate_inclusion country: @country, in: COUNTRIES
      end

      def before_render
        with_image(src: cdn_link_url(task.t_attached_or_default(:image, placeholder: 'placeholder300x200.png')))
        with_header(title: task.name)
        with_summary { task.summary } if show_summary?
      end

      def activity_type?
        task.is_a?(ActivityType)
      end

      def activities_index?
        Flipper.enabled?(:activities_index, current_user)
      end

      def show_summary? = @show_summary

      def primary_tags
        return [[task.category.name, t('tasks.category')]] unless activity_type?

        if activities_index?
          subject_areas.map { |subject_area| [subject_area.name, subject_area_tooltip] }
        else
          subjects.map { |subject| [t(subject.i18n_key), t('activity_types.subjects')] }
        end
      end

      def secondary_tags
        return [] unless activity_type?

        if activities_index?
          learning_stage_tag_labels
        else
          key_stage_tag_labels.map { |label| [label, t('activity_types.key_stages')] }
        end
      end

      private

      def learning_stages = task.learning_stages.for_country(country).by_position
      def key_stages = task.key_stages.by_name
      def subject_areas = task.subject_areas.for_country(country).by_name
      def subjects = task.subjects.by_name

      def learning_stage_tag_labels
        learning_stages.map { |stage| [stage.abbreviation, stage.name] }
      end

      def key_stage_tag_labels
        key_stages
          .sort_by { |key_stage| key_stage.name[/\d+/].to_i }
          .map { |key_stage| t(key_stage.i18n_key) }
      end

      def durations = task.durations.by_name

      def subject_area_tooltip = t("activity_types.subject_area_label.#{country}")

      def duration_label = durations.one? ? durations.first.name : t('activity_types.duration_various')

      def duration_tooltip
        return t('activity_types.duration_tooltip') if durations.one?

        t('activity_types.duration_tooltip_multiple', durations: durations.map(&:name).to_sentence)
      end
    end
  end
end
