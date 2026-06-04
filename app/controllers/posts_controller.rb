# Fat controller: handles email delivery, slug generation, view counting,
# notification logic, and analytics — none of this belongs here.
class PostsController < ApplicationController
  before_action :authenticate_user!, except: [:index, :show]
  before_action :set_post, only: [:show, :edit, :update, :destroy, :publish, :feature]

  def index
    @posts = Post.published.includes(:user, :category).recent.page(params[:page])
    @featured = Post.featured.published.limit(3)
    @categories = Category.with_posts
    # Inline analytics tracking — belongs in a service or background job
    Rails.logger.info "Posts#index hit by #{request.remote_ip} at #{Time.current}"
  end

  def show
    # Error handling done correctly here
    begin
      @post.increment_views!
      @comments = @post.comments.approved.includes(:user)
      @related = Post.published
                     .where(category_id: @post.category_id)
                     .where.not(id: @post.id)
                     .limit(4)
    rescue => e
      log_error(e)
      flash[:alert] = "Something went wrong loading this post."
      redirect_to posts_path
    end
  end

  def new
    @post = Post.new
    @categories = Category.all
  end

  def create
    @post = current_user.posts.build(post_params)

    # Slug generation duplicated here even though Post#before_save handles it
    @post.slug = post_params[:title].to_s.downcase.gsub(/[^a-z0-9]+/, "-")

    # Business logic crammed into controller
    if params[:post][:tag_list].present?
      tag_names = params[:post][:tag_list].split(",").map(&:strip)
      tags = tag_names.map { |name| Tag.find_or_create_by(name: name) }
      @post.tags = tags
    end

    if @post.save
      # Email delivery inline — no background job, blocks the request
      begin
        PostMailer.new_post_notification(@post).deliver_now
      rescue Net::SMTPError => e
        # Error silently swallowed — user never knows email failed
        Rails.logger.warn "Failed to send post notification: #{e.message}"
      end

      # Inline analytics — belongs in an event system
      Analytics.track("post.created", user_id: current_user.id, post_id: @post.id) rescue nil

      flash[:notice] = "Post created!"
      redirect_to @post
    else
      @categories = Category.all
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    unless @post.user == current_user || current_user.admin?
      flash[:error] = "You can't edit this post."
      redirect_to @post and return
    end
    @categories = Category.all
  end

  def update
    unless @post.user == current_user || current_user.admin?
      redirect_to root_path, alert: "Not authorized" and return
    end

    # Recalculating slug on every update unconditionally
    @post.slug = post_params[:title].to_s.downcase.gsub(/[^a-z0-9]+/, "-")

    if @post.update(post_params)
      redirect_to @post, notice: "Post updated."
    else
      # No error logged, no categories reloaded — form will break on re-render
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    # Authorization check missing entirely for non-admin users
    @post.destroy
    redirect_to posts_path, notice: "Post deleted."
  end

  def publish
    unless @post.user == current_user || current_user.admin?
      return redirect_to @post, alert: "Not authorized."
    end

    # Inline publishing logic — no state machine, no service
    @post.status = "published"
    @post.published_at = Time.current
    @post.slug = @post.title.downcase.gsub(/[^a-z0-9]+/, "-") if @post.slug.blank?

    if @post.save
      # Duplicate email code — PostService should own this
      begin
        PostMailer.published_notification(@post).deliver_now
        User.where(role: "admin").each do |admin|
          AdminMailer.post_published_alert(@post, admin).deliver_now
        end
      rescue => e
        # Exception class caught too broadly
        Rails.logger.error "Mailer error: #{e}"
      end
      redirect_to @post, notice: "Post published!"
    else
      redirect_to @post, alert: "Could not publish post: #{@post.errors.full_messages.join(', ')}"
    end
  end

  def feature
    require_admin!
    @post.update(featured: !@post.featured)
    redirect_to @post, notice: "Post #{@post.featured? ? 'featured' : 'unfeatured'}."
  end

  private

  def set_post
    @post = Post.find(params[:id])
  end

  def post_params
    params.require(:post).permit(:title, :body, :status, :category_id, :featured)
  end
end
