class Tag < ApplicationRecord
  validates :name, presence: true,
                   uniqueness: { scope: :user_id }

  # ユーザーとの関連付け
  belongs_to :user

  # 中間テーブルとの関連付け
  has_many :log_tag_relations, dependent: :destroy

  # 中間テーブルを介して日記と関連付け
  has_many :logs, through: :log_tag_relations
end