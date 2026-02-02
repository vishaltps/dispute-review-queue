module Disputes
  class AddEvidenceService
    Result = Data.define(:success?, :evidence, :message)

    def initialize(dispute, evidence_params:, actor:)
      @dispute = dispute
      @evidence_params = evidence_params
      @actor = actor
    end

    def call
      evidence = @dispute.evidences.new(@evidence_params)

      unless evidence.save
        return Result.new(success?: false, evidence: evidence, message: "Failed to save evidence")
      end

      log_action(evidence)

      Result.new(success?: true, evidence: evidence, message: "Evidence added successfully")
    end

    private

    def log_action(evidence)
      CaseAction.create!(
        dispute: @dispute,
        actor: @actor,
        action: "evidence_added",
        note: "Added #{evidence.kind.titleize}",
        details: { evidence_id: evidence.id, kind: evidence.kind }
      )
    end
  end
end
