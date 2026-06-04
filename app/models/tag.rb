class Tag < ApplicationRecord
  has_many :post_tags, dependent: :destroy
  has_many :posts, through: :post_tags
  # No validations — tag name can be blank, duplicate, 10000 characters
end
