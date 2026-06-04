class Post < ApplicationRecord
  belongs_to :user
  belongs_to :category, optional: true
  has_many :comments, dependent: :destroy
  has_many :post_tags, dependent: :destroy
  has_many :tags, through: :post_tags

  # Some validations present, others missing (status, slug uniqueness not validated)
  validates :title, presence: true, length: { minimum: 5 }
  validates :body, presence: true

  # No validation on status — "draft", "published", "archived", or garbage all accepted
  # No uniqueness validation on slug

  STATUSES = %w[draft published archived].freeze

  scope :published, -> { where(status: "published") }
  scope :featured, -> { where(featured: true) }
  scope :recent, -> { order(created_at: :desc) }

  before_save :generate_slug, if: -> { slug.blank? }

  def published?
    status == "published"
  end

  def generate_slug
    self.slug = title.downcase.gsub(/[^a-z0-9]+/, "-").gsub(/^-|-$/, "")
  end

  # N+1 hiding in plain sight
  def author_name
    user.username
  end

  def increment_views!
    update_column(:views_count, views_count + 1)
  end
end
