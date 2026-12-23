class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable
  has_many :tags, dependent: :destroy
  has_many :logs
  has_many :logs, dependent: :destroy #追記 ユーザーが削除されたら、ツイートも削除されるようになります。すでに書いてある場合は追記しなくて大丈夫です。
  validates :name, presence: true #追記
  validates :profile, length: { maximum: 200 } #追記  
  has_one_attached :image 
  after_create :create_default_tags

  private

  def create_default_tags
    default_tags = %w[
      朝ごはん
      昼ごはん
      夜ごはん
    ]

    default_tags.each do |tag_name|
      tags.create(name: tag_name)
    end
  end  
end
