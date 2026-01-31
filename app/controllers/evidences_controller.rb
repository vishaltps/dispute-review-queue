class EvidencesController < ApplicationController
  before_action :require_manage_disputes
  before_action :set_dispute

  def new
    @evidence = @dispute.evidences.new
  end

  def create
    @evidence = @dispute.evidences.new(evidence_params)

    if @evidence.save
      CaseAction.create!(
        dispute: @dispute,
        actor: Current.user.email_address,
        action: "evidence_added",
        note: "Added #{@evidence.kind.titleize}",
        details: { evidence_id: @evidence.id, kind: @evidence.kind }
      )
      redirect_to @dispute, notice: "Evidence added successfully"
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def set_dispute
    @dispute = Dispute.find(params[:dispute_id])
  end

  def evidence_params
    params.require(:evidence).permit(:kind, :file, metadata: [:content])
  end
end
