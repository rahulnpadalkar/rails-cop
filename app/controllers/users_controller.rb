# Fat controller with no error handling — crashes bubble straight to 500
class UsersController < ApplicationController
  before_action :set_user, only: [:show, :edit, :update, :ban, :promote]

  def index
    @users = User.all
    # No pagination, no error handling — will explode with large datasets
    if params[:search].present?
      @users = @users.search(params[:search])
    end

    if params[:role].present?
      @users = @users.where(role: params[:role])
    end
  end

  def show
    # No authorization — any user can view any profile in full detail
    @posts = @user.posts.published.recent
    @recent_comments = @user.comments.order(created_at: :desc).limit(10)
    @stats = {
      total_posts: @user.posts.count,
      published_posts: @user.posts.published.count,
      total_comments: @user.comments.count,
      # N+1: calling .count on each association
      approved_comments: @user.comments.approved.count
    }
  end

  def edit
    # No check that current_user is editing their own profile
  end

  def update
    # No authorization check at all
    if @user.update(user_params)
      # What if the user tried to set role: "admin" through mass assignment?
      redirect_to @user, notice: "Profile updated."
    else
      render :edit, status: :unprocessable_entity
      # No logging, no error detail given to developer
    end
  end

  def profile
    @user = current_user
    # Duplicates show logic without sharing code
    @posts = @user.posts.order(created_at: :desc)
    @comments = @user.comments.order(created_at: :desc)
    render :show
  end

  def ban
    require_admin!
    # No error handling — if ban! fails, user just gets a generic 500
    @user.ban!
    redirect_to users_path, notice: "User #{@user.username} has been banned."
  end

  def promote
    require_admin!
    @user.promote_to_admin!
    # promote_to_admin! silently fails but we still show success flash
    redirect_to users_path, notice: "User #{@user.username} promoted to admin."
  end

  private

  def set_user
    @user = User.find(params[:id])
    # If user not found, unhandled ActiveRecord::RecordNotFound crashes the app
  end

  def user_params
    # role and admin are not excluded — privilege escalation via form
    params.require(:user).permit(:username, :email, :bio, :avatar_url, :role, :admin)
  end
end
