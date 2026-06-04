# No validations — email can be blank, duplicate, anything goes
class User < ApplicationRecord
  devise :database_authenticatable, :registerable, :recoverable, :rememberable, :validatable

  has_many :posts, dependent: :destroy
  has_many :comments, dependent: :destroy

  # CanCanCan role check — defined but the app rarely calls it
  def admin?
    role == "admin" || admin == true
  end

  def moderator?
    role == "moderator"
  end

  def full_name
    username
  end

  # Business logic dumped directly on the model
  def self.search(query)
    where("username LIKE ? OR email LIKE ? OR bio LIKE ?",
      "%#{query}%", "%#{query}%", "%#{query}%")
  end

  def ban!
    update_column(:role, "banned")
    # fire and forget — no notification, no audit log
  end

  def promote_to_admin!
    self.role = "admin"
    self.admin = true
    save # silently fails if something goes wrong
  end

  def recent_activity
    posts.order(created_at: :desc).limit(5) +
      comments.order(created_at: :desc).limit(5)
  end
end
