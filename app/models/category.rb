class Category < ApplicationRecord
  has_many :posts, dependent: :nullify

  # This model DOES have proper validations (contrast with User, Comment)
  validates :name, presence: true, uniqueness: { case_sensitive: false }, length: { maximum: 50 }
  validates :slug, presence: true, uniqueness: true,
                   format: { with: /\A[a-z0-9-]+\z/, message: "only lowercase letters, numbers, and hyphens" }

  before_validation :generate_slug, on: :create

  scope :with_posts, -> { joins(:posts).distinct }

  def generate_slug
    self.slug ||= name.to_s.downcase.gsub(/[^a-z0-9]+/, "-").strip
  end

  def post_count
    posts.published.count
  end
end
