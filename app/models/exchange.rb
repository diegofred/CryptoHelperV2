class Exchange < ApplicationRecord
  has_many :markets, dependent: :destroy

  validates :name, presence: true
  validates :slug, presence: true, uniqueness: true
end
