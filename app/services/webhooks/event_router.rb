module Webhooks
  class EventRouter
    HANDLERS = {
      "dispute.opened"  => Handlers::DisputeOpened,
      "dispute.updated" => Handlers::DisputeUpdated,
      "dispute.closed"  => Handlers::DisputeClosed
    }.freeze

    def initialize(webhook_event)
      @webhook_event = webhook_event
    end

    def call
      handler_class = HANDLERS[@webhook_event.event_type]

      unless handler_class
        @webhook_event.mark_failed!("Unknown event type: #{@webhook_event.event_type}")
        return
      end

      payload = @webhook_event.payload.with_indifferent_access

      ActiveRecord::Base.transaction do
        handler_class.new(@webhook_event, payload).call
      end
    end
  end
end
