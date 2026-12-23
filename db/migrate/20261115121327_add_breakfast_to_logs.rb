class AddBreakfastToLogs < ActiveRecord::Migration[8.1]
  def change
    add_column :logs, :breakfast, :string
  end
end
