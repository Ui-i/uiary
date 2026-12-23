class AddStartTimeToLogs < ActiveRecord::Migration[8.1]
  def change
    add_column :logs, :start_time, :datetime
  end
end
