class EvidencesController < ApplicationController
  before_action :require_manage_disputes
  before_action :set_dispute

  def new
    @evidence = @dispute.evidences.new
  end

  def create
    result = Disputes::AddEvidenceService.new(
      @dispute,
      evidence_params: evidence_params,
      actor: Current.user.email_address
    ).call

    if result.success?
      redirect_to @dispute, notice: result.message
    else
      @evidence = result.evidence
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
