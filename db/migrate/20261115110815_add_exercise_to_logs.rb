class AddExerciseToLogs < ActiveRecord::Migration[8.1]
  def change
    add_column :logs, :exercise, :float
  end
end
