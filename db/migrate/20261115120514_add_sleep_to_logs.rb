class AddSleepToLogs < ActiveRecord::Migration[8.1]
  def change
    add_column :logs, :sleep, :float
  end
end
