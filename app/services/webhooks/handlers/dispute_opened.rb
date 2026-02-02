module Webhooks
  module Handlers
    class DisputeOpened < Base
      def call
        charge = find_or_create_charge
        dispute = Dispute.find_or_initialize_by(external_id: @payload[:dispute_external_id])

        if dispute.persisted?
          @webhook_event.update!(status: "skipped")
          return
        end

        dispute.assign_attributes(
          charge: charge,
          amount_cents: @payload[:amount].to_i,
          currency: @payload[:currency],
          opened_at: @webhook_event.occurred_at,
          external_payload: @payload
        )
        dispute.save!

        log_action(dispute, "dispute_opened", "Dispute created via webhook")
        @webhook_event.mark_processed!
      end
    end
  end
end
