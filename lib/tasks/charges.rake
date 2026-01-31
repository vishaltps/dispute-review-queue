namespace :charges do
  desc "Generate sample charges. Usage: rake charges:generate[count]"
  task :generate, [:count] => :environment do |_t, args|
    count = (args[:count] || 20).to_i
    count.times do |i|
      charge = Charge.find_or_create_by!(external_id: "ch_sample_#{i + 1}") do |c|
        c.amount_cents = rand(500..100_000)
        c.currency = "usd"
      end
      puts "Charge: #{charge.external_id} — $#{charge.amount_dollars}"
    end
    puts "Generated #{count} sample charges."
  end
end
