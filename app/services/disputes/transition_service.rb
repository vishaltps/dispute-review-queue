module Disputes
  class TransitionService
    Result = Data.define(:success?, :message)

    def initialize(dispute, event:, actor:, note: nil)
      @dispute = dispute
      @event = event.to_sym
      @actor = actor
      @note = note
    end

    def call
      return Result.new(success?: false, message: "Cannot perform that transition") unless @dispute.aasm.may_fire_event?(@event)

      from_status = @dispute.status

      @dispute.aasm.fire!(@event)
      log_action(from_status)

      Result.new(success?: true, message: "Dispute transitioned to #{@dispute.status.titleize}")
    end

    private

    def log_action(from_status)
      CaseAction.create!(
        dispute: @dispute,
        actor: @actor,
        action: "transition_#{@event}",
        note: @note,
        details: { from: from_status, to: @dispute.status }
      )
    end
  end
end
