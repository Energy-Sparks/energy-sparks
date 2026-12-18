# == Schema Information
#
# Table name: activity_types
#
#  id                     :bigint(8)        not null, primary key
#  active                 :boolean          default(TRUE)
#  custom                 :boolean          default(FALSE)
#  data_driven            :boolean          default(FALSE)
#  deprecated_description :text
#  fuel_type              :string           default([]), is an Array
#  maximum_frequency      :integer          default(10)
#  name                   :string
#  score                  :integer
#  show_on_charts         :boolean          default(TRUE)
#  summary                :string
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  activity_category_id   :bigint(8)        not null
#
# Indexes
#
#  index_activity_types_on_active                (active)
#  index_activity_types_on_activity_category_id  (activity_category_id)
#
# Foreign Keys
#
#  fk_rails_...  (activity_category_id => activity_categories.id)
#

class ActivityType < ApplicationRecord
  extend Mobility
  include TransifexSerialisable
  include Searchable
  include TranslatableAttachment
  include FuelTypeable
  include Task

  translates :name, type: :string, fallbacks: { cy: :en }
  translates :summary, type: :string, fallbacks: { cy: :en }
  translates :description, backend: :action_text
  translates :school_specific_description, backend: :action_text
  translates :download_links, backend: :action_text

  TX_ATTRIBUTE_MAPPING = {
    school_specific_description: { templated: true }
  }.freeze

  TX_REWRITEABLE_FIELDS = %i[description_cy school_specific_description_cy download_links_cy].freeze

  belongs_to :activity_category
  alias category activity_category

  t_has_one_attached :image

  #### to be removed when we have fully moved over to new classifications
  has_and_belongs_to_many :key_stages, join_table: :activity_type_key_stages
  has_and_belongs_to_many :impacts, join_table: :activity_type_impacts
  has_and_belongs_to_many :subjects, join_table: :activity_type_subjects
  has_and_belongs_to_many :activity_timings, join_table: :activity_type_timings
  ####

  has_many :activity_type_learning_stages, class_name: 'Activities::ActivityTypeLearningStage', dependent: :destroy
  has_many :activity_type_subject_areas, class_name: 'Activities::ActivityTypeSubjectArea', dependent: :destroy

  has_many :learning_stages, through: :activity_type_learning_stages
  has_many :subject_areas, through: :activity_type_subject_areas, class_name: 'Activities::SubjectArea'

  label_types :aim, :duration, :topic

  scope :active, -> { where(active: true) }
  scope :not_custom, -> { where(custom: false) }

  scope :active_and_not_custom, -> { active.not_custom }
  scope :data_driven, -> { where(data_driven: true) }

  scope :random_suggestions, -> { active }
  scope :custom_last, -> { order(:custom) }
  scope :by_name, -> { order(name: :asc) }
  scope :by_id, -> { order(id: :asc) }
  scope :live_data, -> { joins(:activity_category).merge(ActivityCategory.live_data) }
  scope :for_key_stages, ->(key_stages) { joins(:key_stages).where(key_stages: { id: key_stages.map(&:id) }).distinct }
  # Subqueries rather than joins, so several of these can be combined with AND
  # without their join aliases colliding
  scope :for_learning_stages, lambda { |learning_stages|
    where(id: Activities::ActivityTypeLearningStage
              .where(learning_stage_id: learning_stages.map(&:id))
              .select(:activity_type_id))
  }
  scope :for_subject_areas, lambda { |subject_areas|
    where(id: Activities::ActivityTypeSubjectArea
              .where(subject_area_id: subject_areas.map(&:id))
              .select(:activity_type_id))
  }
  scope :for_subjects, ->(subjects) { joins(:subjects).where(subjects: { id: subjects.map(&:id) }).distinct }
  scope :not_including, ->(records = []) { where.not(id: records) }
  scope :tx_resources, -> { active.order(:id) }

  validates :name, :score, presence: true
  validates :name, uniqueness: { scope: :activity_category_id } # rubocop:disable Rails/UniqueValidationWithoutIndex
  validates :score, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validate :all_fuel_types_are_in_valid_fuel_types_list

  has_many :activity_type_suggestions
  has_many :suggested_types, through: :activity_type_suggestions
  has_many :activities, inverse_of: :activity_type

  # old relationships to be removed when todos feature removed
  has_many :programme_activities

  # old relationships to be removed when todos feature removed
  has_many :programme_type_activity_types
  has_many :programme_types, through: :programme_type_activity_types

  # old relationships to be removed when todos feature removed
  has_many :audit_activity_types
  has_many :audits, through: :audit_activity_types

  has_many :link_rewrites, as: :rewriteable

  accepts_nested_attributes_for :link_rewrites, reject_if: proc { |attributes|
    attributes[:source].blank?
  }, allow_destroy: true

  accepts_nested_attributes_for :activity_type_suggestions, reject_if: proc { |attributes|
    attributes[:suggested_type_id].blank?
  }, allow_destroy: true

  before_save :copy_searchable_attributes

  def suggested_from
    ActivityType.joins(:activity_type_suggestions).where('activity_type_suggestions.suggested_type_id = ?', id)
  end

  def referenced_from_find_out_mores
    AlertTypeRating.joins(:alert_type_rating_activity_types).where(
      'alert_type_rating_activity_types.activity_type_id = ?', id
    )
  end

  def key_stage_list
    key_stages.map(&:name).sort.join(', ')
  end

  def name_with_key_stages
    "#{name} (#{key_stage_list})"
  end

  def school_specific_description_or_fallback
    school_specific_description.presence || description
  end

  delegate :for_school, to: :activities, prefix: true

  def grouped_school_count
    activities.group(:school).count
  end

  def unique_school_count
    activities.select(:school_id).distinct.count
  end

  # override default name for this resource in transifex
  def tx_name
    name
  end

  def count_existing_for_academic_year(school, academic_year)
    school.observations.joins(:activity).where(activities: { activity_type: self })
          .in_academic_year(academic_year).with_points.distinct.count(:activity_id)
  end

  def public_type
    :activity
  end

  def self.grouped_by_category
    includes(:string_translations, activity_category: :string_translations)
      .custom_last
      .i18n.order(:name)
      .group_by(&:activity_category)
      .sort_by { |category, _| category.name.downcase }
  end

  private

  def copy_searchable_attributes
    self[:name] = name(locale: :en)
  end

  class << self
    private

    def searchable_filter(show_all: false)
      if show_all
        %|"#{table_name}"."active" in ('true', 'false') AND "#{table_name}"."custom" = 'false'|
      else
        %("#{table_name}"."active" = 'true' AND "#{table_name}"."custom" = 'false')
      end
    end

    def searchable_body_field
      'description'
    end

    def searchable_metadata_fields
      %w[name summary]
    end
  end
end
