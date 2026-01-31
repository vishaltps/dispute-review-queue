class ProcessDisputeEventJob < ApplicationJob
  queue_as :critical
  sidekiq_options retry: 5

  def perform(webhook_event_id)
    webhook_event = WebhookEvent.find(webhook_event_id)
    return if webhook_event.status == "processed"

    DisputeEventProcessor.new(webhook_event).process
  rescue StandardError => e
    webhook_event&.mark_failed!(e.message)
    raise
  end
end
