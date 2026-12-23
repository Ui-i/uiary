class AddLunchToLogs < ActiveRecord::Migration[8.1]
  def change
    add_column :logs, :lunch, :string
  end
end
