# Create default users
puts "=== Creating users ==="
[
  { email_address: "admin@example.com", password: "password123", role: "admin" },
  { email_address: "reviewer@example.com", password: "password123", role: "reviewer" },
  { email_address: "readonly@example.com", password: "password123", role: "read_only" }
].each do |attrs|
  user = User.find_or_create_by!(email_address: attrs[:email_address]) do |u|
    u.password = attrs[:password]
    u.role = attrs[:role]
  end
  puts "  #{user.email_address} (#{user.role})"
end

# Create sample charges and disputes
puts "\n=== Creating sample data ==="
statuses = %w[open needs_evidence awaiting_decision won lost]

20.times do |i|
  charge = Charge.find_or_create_by!(external_id: "ch_seed_#{i + 1}") do |c|
    c.amount_cents = rand(500..100_000)
    c.currency = "usd"
  end

  status = statuses.sample
  dispute = Dispute.find_or_create_by!(external_id: "dp_seed_#{i + 1}") do |d|
    d.charge = charge
    d.amount_cents = charge.amount_cents
    d.currency = "usd"
    d.status = status
    d.opened_at = rand(1..30).days.ago
    d.closed_at = %w[won lost].include?(status) ? rand(1..5).days.ago : nil
    d.external_payload = { source: "seed", index: i + 1 }
  end

  CaseAction.find_or_create_by!(dispute: dispute, action: "seeded") do |ca|
    ca.actor = "system"
    ca.note = "Created by db:seed"
  end

  puts "  Dispute #{dispute.external_id} (#{dispute.status}) — $#{dispute.amount_dollars}"
end

puts "\nSeeding complete!"
puts "  Users: #{User.count}"
puts "  Charges: #{Charge.count}"
puts "  Disputes: #{Dispute.count}"
