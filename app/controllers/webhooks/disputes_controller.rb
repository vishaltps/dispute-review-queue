module Webhooks
  class DisputesController < ActionController::API
    REQUIRED_FIELDS = %w[event_id event_type dispute_external_id charge_external_id amount currency status occurred_at].freeze

    def create
      unless valid_payload?
        return render json: { status: "error", message: "Missing required fields" }, status: :unprocessable_entity
      end

      webhook_event = WebhookEvent.find_or_initialize_by(
        external_id: params[:event_id],
        event_type: params[:event_type]
      )

      if webhook_event.persisted?
        return render json: { status: "duplicate", webhook_event_id: webhook_event.id }
      end

      webhook_event.assign_attributes(
        payload: webhook_params,
        occurred_at: params[:occurred_at]
      )
      webhook_event.save!

      ProcessDisputeEventJob.perform_later(webhook_event.id)
      render json: { status: "accepted", webhook_event_id: webhook_event.id }
    end

    private

    def valid_payload?
      REQUIRED_FIELDS.all? { |field| params[field].present? }
    end

    def webhook_params
      params.permit(:event_id, :event_type, :dispute_external_id, :charge_external_id,
                     :amount, :currency, :status, :occurred_at, :outcome).to_h
    end
  end
end
