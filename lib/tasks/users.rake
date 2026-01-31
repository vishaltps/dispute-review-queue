namespace :users do
  desc "Create a user with given role. Usage: rake users:create[email,password,role]"
  task :create, [:email, :password, :role] => :environment do |_t, args|
    user = User.create!(
      email_address: args[:email],
      password: args[:password],
      role: args[:role] || "read_only"
    )
    puts "Created user: #{user.email_address} with role: #{user.role}"
  end

  desc "Create default users for development"
  task seed: :environment do
    [
      { email_address: "admin@example.com", password: "password123", role: "admin" },
      { email_address: "reviewer@example.com", password: "password123", role: "reviewer" },
      { email_address: "readonly@example.com", password: "password123", role: "read_only" }
    ].each do |attrs|
      user = User.find_or_create_by!(email_address: attrs[:email_address]) do |u|
        u.password = attrs[:password]
        u.role = attrs[:role]
      end
      puts "User: #{user.email_address} (#{user.role})"
    end
  end
end
