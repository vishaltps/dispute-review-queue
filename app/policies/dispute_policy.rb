class DisputePolicy
  attr_reader :user, :dispute

  def initialize(user, dispute = nil)
    @user = user
    @dispute = dispute
  end

  def transition?
    user&.can_manage_disputes? || false
  end

  def add_evidence?
    user&.can_manage_disputes? && dispute && !dispute.won? && !dispute.lost?
  end

  def manage?
    user&.can_manage_disputes? || false
  end
end
