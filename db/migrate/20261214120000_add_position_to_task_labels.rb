# frozen_string_literal: true

class AddPositionToTaskLabels < ActiveRecord::Migration[8.1]
  DURATION_POSITIONS = {
    'Under 30 mins' => 1,
    'Under 1 hr' => 2,
    'Over 1 hr' => 3,
    'Half a day' => 4,
    'Day or over' => 5
  }.freeze

  def up
    add_column :task_labels, :position, :integer

    DURATION_POSITIONS.each do |name, position|
      Task::Label.where(label_type: :duration).i18n.where(name:).find_each do |label|
        label.update!(position:)
      end
    end
  end

  def down
    remove_column :task_labels, :position
  end
end
