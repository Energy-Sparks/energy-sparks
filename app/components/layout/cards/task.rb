# frozen_string_literal: true

module Layout
  module Cards
    class Task < LayoutComponent
      COUNTRIES = Enums::Country::ENUM_COUNTRY.keys.freeze
      private_constant :COUNTRIES

      attr_reader :task, :country, :recommended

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
      def initialize(task:, country: :england, show_summary: false, recommended: false, **_kwargs)
        super
        @task = task
        @country = country.to_s.downcase.to_sym
        @show_summary = show_summary
        @recommended = recommended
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

      def show_summary? = @show_summary

      def primary_tags
        @primary_tags ||= if activity_type?
                            subject_areas.map { |area| [area.name, subject_area_tooltip] }
                          else
                            [[task.category.name, t('common.category')]]
                          end
      end

      def secondary_tags
        @secondary_tags ||= activity_type? ? learning_stage_tag_labels : []
      end

      private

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

      def learning_stage_tag_labels
        learning_stages.map { |stage| [stage.abbreviation, stage.name] }
      end

      def durations
        @durations ||= task.durations.sort_by(&:name)
      end

      def subject_area_tooltip = t("activity_types.subject_area_label.#{country}")

      def duration_label = durations.one? ? durations.first.name : t('activity_types.duration_various')

      def duration_tooltip
        return t('activity_types.duration_tooltip') if durations.one?

        t('activity_types.duration_tooltip_multiple', durations: durations.map(&:name).to_sentence)
      end
    end
  end
end
