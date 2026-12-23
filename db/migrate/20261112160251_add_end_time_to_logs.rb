class AddEndTimeToLogs < ActiveRecord::Migration[8.1]
  def change
    add_column :logs, :end_time, :datetime
  end
end
