# frozen_string_literal: true

module Layout
  module Cards
    class Task
      class QuickPreviewButtonComponent < ViewComponent::Base
        attr_reader :trigger_id, :modal_id

        def initialize(trigger_id:, modal_id:)
          super()
          @trigger_id = trigger_id
          @modal_id = modal_id
        end
      end
    end
  end
end
