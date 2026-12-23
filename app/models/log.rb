class Log < ApplicationRecord
 belongs_to :user
 #tweetsテーブルから中間テーブルに対する関連付け
 has_many :log_tag_relations, dependent: :destroy
 #tweetsテーブルから中間テーブルを介してTagsテーブルへの関連付け
 has_many :tags, through: :log_tag_relations
 has_one_attached :image
end
