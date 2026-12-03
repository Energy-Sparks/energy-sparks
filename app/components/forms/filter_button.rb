# frozen_string_literal: true

module Forms
  class FilterButton < ApplicationComponent
    attr_reader :title, :description, :icon, :url

    def initialize(title:, description:, icon:, url:, selected: false, **_kwargs) # rubocop:disable Metrics/ParameterLists
      super
      @title = title
      @description = description
      @icon = icon
      @url = url
      @selected = selected

      add_classes('card h-100 text-decoration-none')
      add_classes('border-2 border-success selected bg-teal-pale') if selected?
    end

    def selected?
      @selected
    end
  end
end
