module Webhooks
  module Handlers
    class DisputeUpdated < Base
      def call
        dispute = Dispute.find_by!(external_id: @payload[:dispute_external_id])

        if @webhook_event.occurred_at < dispute.updated_at
          @webhook_event.update!(status: "skipped")
          return
        end

        transition_dispute(dispute, @payload[:status])
        dispute.update!(external_payload: @payload)

        log_action(dispute, "dispute_updated", "Dispute updated via webhook to #{@payload[:status]}")
        @webhook_event.mark_processed!
      end

      private

      def transition_dispute(dispute, new_status)
        case new_status
        when "needs_evidence"
          dispute.request_evidence! if dispute.may_request_evidence?
        when "awaiting_decision"
          dispute.submit_evidence! if dispute.may_submit_evidence?
        when "won"
          transition_to_closed(dispute, :won)
        when "lost"
          transition_to_closed(dispute, :lost)
        end
      end
    end
  end
end
