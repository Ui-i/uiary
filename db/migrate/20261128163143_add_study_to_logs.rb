class AddStudyToLogs < ActiveRecord::Migration[8.1]
  def change
    add_column :logs, :study, :float
  end
end
