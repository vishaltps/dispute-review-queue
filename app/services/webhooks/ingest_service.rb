module Webhooks
  class IngestService
    Result = Data.define(:status, :webhook_event_id, :error)

    def initialize(params)
      @params = params
    end

    def call
      return Result.new(status: :invalid, webhook_event_id: nil, error: "Missing required fields") unless valid_payload?

      webhook_event = WebhookEvent.find_or_initialize_by(
        external_id: @params[:event_id],
        event_type: @params[:event_type]
      )

      if webhook_event.persisted?
        return Result.new(status: :duplicate, webhook_event_id: webhook_event.id, error: nil)
      end

      webhook_event.assign_attributes(
        payload: webhook_params,
        occurred_at: @params[:occurred_at]
      )
      webhook_event.save!

      ProcessDisputeEventJob.perform_later(webhook_event.id)

      Result.new(status: :accepted, webhook_event_id: webhook_event.id, error: nil)
    end

    private

    REQUIRED_FIELDS = %w[event_id event_type dispute_external_id charge_external_id amount currency status occurred_at].freeze

    def valid_payload?
      REQUIRED_FIELDS.all? { |field| @params[field].present? }
    end

    PAYLOAD_FIELDS = %i[event_id event_type dispute_external_id charge_external_id amount currency status occurred_at outcome].freeze

    def webhook_params
      @params.permit(*PAYLOAD_FIELDS).to_h
    end
  end
end
