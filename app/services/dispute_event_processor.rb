class DisputeEventProcessor
  def initialize(webhook_event)
    @webhook_event = webhook_event
    @payload = webhook_event.payload.with_indifferent_access
  end

  def process
    ActiveRecord::Base.transaction do
      case @webhook_event.event_type
      when "dispute.opened"
        handle_opened
      when "dispute.updated"
        handle_updated
      when "dispute.closed"
        handle_closed
      else
        @webhook_event.mark_failed!("Unknown event type: #{@webhook_event.event_type}")
        return
      end
    end
  end

  private

  def handle_opened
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

  def handle_updated
    dispute = Dispute.find_by!(external_id: @payload[:dispute_external_id])

    if @webhook_event.occurred_at < dispute.updated_at
      @webhook_event.update!(status: "skipped")
      return
    end

    new_status = @payload[:status]
    transition_dispute(dispute, new_status)
    dispute.update!(external_payload: @payload)

    log_action(dispute, "dispute_updated", "Dispute updated via webhook to #{new_status}")
    @webhook_event.mark_processed!
  end

  def handle_closed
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

  def transition_to_closed(dispute, outcome)
    dispute.request_evidence! if dispute.may_request_evidence?
    dispute.submit_evidence! if dispute.may_submit_evidence?
    outcome == :won ? dispute.win! : dispute.lose!
  end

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
end
