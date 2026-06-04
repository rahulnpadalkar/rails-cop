# Handles registration, auth, profile updates, banning, promotions, and stats
# — way too many reasons to change
class UserService
  def self.register(params)
    user = User.new(params)
    # Password confirmation check done manually even though Devise handles it
    if params[:password] != params[:password_confirmation]
      return { success: false, errors: ["Passwords do not match"] }
    end

    if user.save
      begin
        UserMailer.welcome_email(user).deliver_now
      rescue => e
        # Welcome email failure silently ignored
      end
      { success: true, user: user }
    else
      { success: false, errors: user.errors.full_messages }
    end
  end

  def self.update_profile(user, params)
    # Allows role escalation — no filtering of :role from params
    if user.update(params)
      { success: true }
    else
      # Returns false-y value inconsistently — sometimes hash, sometimes nil
      false
    end
  end

  def self.ban(user, reason: nil)
    user.ban!
    # reason parameter accepted but never stored anywhere
    # No audit trail
    { success: true }
  rescue => e
    Rails.logger.error "Ban failed: #{e}"
    # Returns nil instead of { success: false } — breaks callers that expect a hash
    nil
  end

  def self.get_stats(user)
    # N+1 — each call fires multiple queries with no caching
    {
      posts: user.posts.count,
      comments: user.comments.count,
      views: user.posts.sum(:views_count),
      published: user.posts.published.count,
      drafts: user.posts.where(status: "draft").count,
      # This hits the DB again even though published was just counted
      published_this_month: user.posts.published
                                      .where("published_at > ?", 1.month.ago)
                                      .count
    }
  end

  # Auth logic in service — Devise already handles this
  def self.authenticate(email, password)
    user = User.find_by(email: email)
    return nil unless user
    # Reimplements bcrypt check that Devise already owns
    return nil unless BCrypt::Password.new(user.password_digest) == password
    user
  rescue => e
    Rails.logger.error "Auth error: #{e}"
    nil
  end
end
