class DisputesController < ApplicationController
  before_action :set_dispute, only: [:show, :transition]
  before_action :require_manage_disputes, only: [:transition]

  def index
    @disputes = Disputes::ListQuery.new(status: params[:status]).call
  end

  def show
    @case_actions = @dispute.case_actions.order(created_at: :desc)
    @evidences = @dispute.evidences.order(created_at: :desc)
  end

  def transition
    result = Disputes::TransitionService.new(
      @dispute,
      event: params[:event],
      actor: Current.user.email_address,
      note: params[:note]
    ).call

    if result.success?
      redirect_to @dispute, notice: result.message
    else
      redirect_to @dispute, alert: result.message
    end
  end

  private

  def set_dispute
    @dispute = Dispute.find(params[:id])
  end
end
