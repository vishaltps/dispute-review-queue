module Webhooks
  module Handlers
    class DisputeClosed < Base
      def call
        dispute = Dispute.find_by!(external_id: @payload[:dispute_external_id])
        outcome = @payload[:outcome] || @payload[:status]

        case outcome
        when "won"
          transition_to_closed(dispute, :won)
        when "lost"
          transition_to_closed(dispute, :lost)
        end

        dispute.update!(external_payload: @payload)
        log_action(dispute, "dispute_closed", "Dispute closed as #{outcome} via webhook")
        @webhook_event.mark_processed!
      end
    end
  end
end
