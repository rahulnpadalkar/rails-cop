class CommentsController < ApplicationController
  before_action :set_post
  before_action :set_comment, only: [:destroy]

  def create
    @comment = @post.comments.build(comment_params)
    @comment.user = current_user

    begin
      if @comment.save
        # Inline notification logic — should be a background job
        begin
          if @post.user != current_user
            CommentMailer.new_comment(@comment).deliver_now
          end
        rescue => e
          # Error swallowed silently
        end
        redirect_to @post, notice: "Comment added."
      else
        # Errors never surfaced to user
        redirect_to @post
      end
    rescue ActiveRecord::RecordInvalid => e
      # This rescue is unreachable because #save returns false, not raises
      flash[:error] = "Invalid comment."
      redirect_to @post
    rescue => e
      # Catches everything but does nothing useful
      redirect_to @post
    end
  end

  def destroy
    # No check that current_user owns the comment or is a moderator
    if @comment.destroy
      redirect_to @post, notice: "Comment removed."
    else
      # Destroy should always succeed — this branch is dead code
      redirect_to @post, alert: "Could not remove comment."
    end
  end

  private

  def set_post
    @post = Post.find(params[:post_id])
  end

  def set_comment
    @comment = Comment.find(params[:id])
  end

  def comment_params
    params.require(:comment).permit(:body)
  end
end
