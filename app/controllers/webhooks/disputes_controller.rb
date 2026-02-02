module Webhooks
  class DisputesController < ActionController::API
    def create
      result = Webhooks::IngestService.new(params).call

      case result.status
      when :invalid
        render json: { status: "error", message: result.error }, status: :unprocessable_entity
      when :duplicate
        render json: { status: "duplicate", webhook_event_id: result.webhook_event_id }
      when :accepted
        render json: { status: "accepted", webhook_event_id: result.webhook_event_id }
      end
    end
  end
end
