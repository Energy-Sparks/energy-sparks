# frozen_string_literal: true

class AddAgeRangeToLearningStages < ActiveRecord::Migration[8.1]
  # The age ranges currently held in the activities locale, keyed by the stage
  # abbreviation so they can be applied to the existing records.
  AGES = {
    'First' => [5, 8],
    'Second' => [8, 11],
    'Third' => [11, 14],
    'Fourth' => [14, 16],
    'Senior' => [16, 18],
    'KS1' => [5, 7],
    'KS2' => [7, 11],
    'KS3' => [11, 14],
    'KS4' => [14, 16],
    'KS5' => [16, 18],
    'PS1' => [3, 5],
    'PS2' => [5, 8],
    'PS3' => [8, 11],
    'PS4' => [11, 14],
    'PS5' => [14, 16]
  }.freeze

  def up
    change_table :learning_stages, bulk: true do |t|
      t.integer :lower_age
      t.integer :upper_age
    end

    AGES.each do |abbreviation, (lower_age, upper_age)|
      LearningStage.i18n.where(abbreviation:).find_each do |stage|
        stage.update!(lower_age:, upper_age:)
      end
    end
  end

  def down
    change_table :learning_stages, bulk: true do |t|
      t.remove :upper_age
      t.remove :lower_age
    end
  end
end
