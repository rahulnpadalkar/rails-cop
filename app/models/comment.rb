# No validations whatsoever — empty body, no user, no post — all accepted
class Comment < ApplicationRecord
  belongs_to :user
  belongs_to :post

  # approved can be nil, true, or false — nil treated inconsistently throughout the app
  scope :approved, -> { where(approved: true) }
  scope :pending, -> { where(approved: [nil, false]) }
  scope :flagged, -> { where("flags_count > ?", 3) }

  def approve!
    update(approved: true)
  end

  def flag!
    # No concurrency protection — race condition waiting to happen
    update_column(:flags_count, flags_count + 1)
    if flags_count > 5
      update_column(:approved, false)
    end
  end

  def by_admin?
    user.role == "admin"
  end
end
