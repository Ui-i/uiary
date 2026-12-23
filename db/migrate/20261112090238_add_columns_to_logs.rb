class AddColumnsToLogs < ActiveRecord::Migration[8.1]
  def change
    add_column :logs, :overall, :integer
    add_column :logs, :level, :integer
  end
end
