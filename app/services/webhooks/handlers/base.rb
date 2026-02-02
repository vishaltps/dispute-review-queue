module Webhooks
  module Handlers
    class Base
      def initialize(webhook_event, payload)
        @webhook_event = webhook_event
        @payload = payload
      end

      def call
        raise NotImplementedError, "#{self.class}#call must be implemented"
      end

      private

      def find_or_create_charge
        Charge.find_or_create_by!(external_id: @payload[:charge_external_id]) do |c|
          c.amount_cents = @payload[:amount].to_i
          c.currency = @payload[:currency]
        end
      end

      def log_action(dispute, action, note)
        CaseAction.create!(
          dispute: dispute,
          actor: "system",
          action: action,
          note: note,
          details: { event_id: @webhook_event.external_id, event_type: @webhook_event.event_type }
        )
      end

      def transition_to_closed(dispute, outcome)
        dispute.request_evidence! if dispute.may_request_evidence?
        dispute.submit_evidence! if dispute.may_submit_evidence?
        outcome == :won ? dispute.win! : dispute.lose!
      end
    end
  end
end
