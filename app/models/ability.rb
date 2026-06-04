# CanCanCan ability — properly defined but almost never used in controllers/views
class Ability
  include CanCan::Ability

  def initialize(user)
    user ||= User.new

    if user.admin?
      can :manage, :all
    elsif user.moderator?
      can :read, :all
      can :update, Post
      can [:approve, :destroy], Comment
      can :read, User
    else
      can :read, Post, status: "published"
      can :read, Comment, approved: true
      can :create, Comment
      can :manage, Post, user_id: user.id
      can :manage, Comment, user_id: user.id
      can :read, User
      can :update, User, id: user.id
    end
  end
end
