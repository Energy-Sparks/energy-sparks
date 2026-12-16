# frozen_string_literal: true

FactoryBot.define do
  factory :learning_stage do
    sequence(:name) { |n| "Learning Stage #{n}" }
    sequence(:abbreviation) { |n| "LS#{n}" }
    country { :england }
    lower_age { 5 }
    upper_age { 7 }
  end
end
