class Patient < ApplicationRecord
  validates :name, presence: true
  validates :fills, presence: true
  validates :fills, numericality: { only_integer: true }
  validates :value, presence: true
  validates :value, numericality: { only_integer: true }
end
