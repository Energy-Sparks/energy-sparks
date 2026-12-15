# frozen_string_literal: true

# A card-shaped control for choosing one option from a small set. Renders as a
# radio button inside its own label, so it behaves like the single choice it is.
module Forms
  class FilterButton < ApplicationComponent
    attr_reader :title, :description, :icon, :icon_text, :url, :name, :value, :variant

    def initialize(title:, description:, url: nil, name: nil, value: nil, icon: nil, icon_text: nil,
                   selected: false, variant: nil, **_kwargs) # rubocop:disable Metrics/ParameterLists
      super
      @title = title
      @description = description
      @icon = icon
      @icon_text = icon_text
      @url = url
      @name = name
      @value = value
      @selected = selected
      @variant = variant

      # Bootstrap's .btn-check + .btn is the documented radio toggle pattern:
      # .btn supplies the states and focus ring, the utilities the card layout.
      add_classes('btn h-100 rounded-3 text-start d-flex align-items-center gap-3 p-3')
      add_classes(selected? ? 'selected btn-primary' : 'btn-secondary')
      add_classes(variant.to_s) if variant
    end

    def selected?
      @selected
    end

    def radio? = name.present?

    def input_id = "#{name}-#{value}".parameterize

    def icon_wrap_classes
      case variant
      when :activity
        class_names(selected? ? 'bg-white text-yellow-medium' : 'bg-yellow-medium text-white')
      when :action
        class_names(selected? ? 'bg-white text-blue-bright' : 'bg-blue-bright text-white')
      else
        class_names(selected? ? 'bg-white text-primary' : 'bg-blue-light text-blue-very-dark')
      end
    end
  end
end
