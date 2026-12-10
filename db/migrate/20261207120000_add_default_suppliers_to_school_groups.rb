# frozen_string_literal: true

class AddDefaultSuppliersToSchoolGroups < ActiveRecord::Migration[8.1]
  def change
    %i[electricity gas solar_pv].each do |fuel|
      add_reference :school_groups, "default_supplier_#{fuel}",
                    foreign_key: { to_table: :suppliers, on_delete: :nullify }
    end
  end
end
