# Doing way too much: persistence, email, analytics, slug, cache busting, notifications
class PostService
  def initialize(user, params)
    @user   = user
    @params = params
  end

  def create
    post = @user.posts.build(@params)

    # Slug logic duplicated (also in Post model and PostsController)
    post.slug = @params[:title].to_s
                               .downcase
                               .gsub(/[^a-z0-9]+/, "-")
                               .gsub(/^-|-$/, "")

    if post.save
      send_notifications(post)
      track_analytics(post)
      bust_cache(post)
      result = { success: true, post: post }
    else
      result = { success: false, errors: post.errors.full_messages }
    end

    result
  rescue => e
    # Swallows all exceptions — caller has no idea what went wrong
    Rails.logger.error "PostService#create failed: #{e.message}"
    { success: false, errors: ["An unexpected error occurred"] }
  end

  def publish(post)
    post.status       = "published"
    post.published_at = Time.current

    if post.save
      # Email inline in service — should be a background job
      PostMailer.published_notification(post).deliver_now
      User.where(role: ["admin", "moderator"]).each do |u|
        AdminMailer.post_published_alert(post, u).deliver_now
      end
      # Updating a counter that's also updated in the controller — duplication
      post.user.update_column(:posts_count, post.user.posts.published.count) rescue nil
      { success: true }
    else
      { success: false, errors: post.errors.full_messages }
    end
  end

  def update(post, params)
    # Slug regenerated on every update, breaking existing URLs
    post.slug = params[:title].to_s.downcase.gsub(/[^a-z0-9]+/, "-")

    if post.update(params)
      track_analytics(post, event: "updated")
      { success: true, post: post }
    else
      { success: false, errors: post.errors.full_messages }
    end
  end

  def delete(post)
    # No soft delete, no audit log, no authorization check
    post.destroy
    # Cache busting duplicated from #create
    bust_cache(post)
    { success: true }
  end

  private

  def send_notifications(post)
    # Synchronous fan-out email — blocks request for every subscriber
    User.all.each do |user|
      next if user == @user
      begin
        PostMailer.new_post_notification(post, user).deliver_now
      rescue => e
        # Silently swallowed per-user failure
      end
    end
  end

  def track_analytics(post, event: "created")
    # HTTP call inline — no retry, no timeout, crashes silently
    Net::HTTP.post(
      URI("http://analytics.internal/events"),
      { event: "post.#{event}", post_id: post.id, user_id: @user.id }.to_json,
      "Content-Type" => "application/json"
    )
  rescue
    nil
  end

  def bust_cache(post)
    Rails.cache.delete("posts/index")
    Rails.cache.delete("posts/#{post.id}")
    Rails.cache.delete("users/#{post.user_id}/posts")
    # Doesn't clear category caches — stale data persists
  end
end
