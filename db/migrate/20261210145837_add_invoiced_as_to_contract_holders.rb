# frozen_string_literal: true

class AddInvoicedAsToContractHolders < ActiveRecord::Migration[8.1]
  def change
    add_column :schools, :invoiced_as, :string
    add_column :school_groups, :invoiced_as, :string
    add_column :funders, :invoiced_as, :string
  end
end
