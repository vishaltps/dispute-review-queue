class DisputesController < ApplicationController
  before_action :set_dispute, only: [:show, :transition]
  before_action :require_manage_disputes, only: [:transition]

  def index
    @disputes = Dispute.includes(:charge).order(opened_at: :desc)
    @disputes = @disputes.where(status: params[:status]) if params[:status].present?
  end

  def show
    @case_actions = @dispute.case_actions.order(created_at: :desc)
    @evidences = @dispute.evidences.order(created_at: :desc)
  end

  def transition
    event = params[:event].to_sym
    from_status = @dispute.status

    if @dispute.aasm.may_fire_event?(event)
      @dispute.aasm.fire!(event)
      CaseAction.create!(
        dispute: @dispute,
        actor: Current.user.email_address,
        action: "transition_#{event}",
        note: params[:note],
        details: { from: from_status, to: @dispute.status }
      )
      redirect_to @dispute, notice: "Dispute transitioned to #{@dispute.status}"
    else
      redirect_to @dispute, alert: "Cannot perform that transition"
    end
  end

  private

  def set_dispute
    @dispute = Dispute.find(params[:id])
  end
end
