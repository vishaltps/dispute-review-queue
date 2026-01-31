require "rails_helper"

RSpec.describe User, type: :model do
  describe "roles" do
    it "defines admin role" do
      user = build(:user, role: "admin")
      expect(user).to be_admin
    end

    it "defines reviewer role" do
      user = build(:user, role: "reviewer")
      expect(user).to be_reviewer
    end

    it "defines read_only role" do
      user = build(:user, role: "read_only")
      expect(user).to be_read_only
    end

    it "defaults to read_only" do
      user = User.new
      expect(user.role).to eq("read_only")
    end
  end

  describe "validations" do
    it "rejects invalid roles" do
      user = build(:user, role: "superadmin")
      expect(user).not_to be_valid
      expect(user.errors[:role]).to be_present
    end
  end

  describe "authorization helpers" do
    it "admin can manage disputes" do
      user = build(:user, role: "admin")
      expect(user.can_manage_disputes?).to be true
    end

    it "reviewer can manage disputes" do
      user = build(:user, role: "reviewer")
      expect(user.can_manage_disputes?).to be true
    end

    it "read_only cannot manage disputes" do
      user = build(:user, role: "read_only")
      expect(user.can_manage_disputes?).to be false
    end

    it "only admin can manage users" do
      expect(build(:user, role: "admin").can_manage_users?).to be true
      expect(build(:user, role: "reviewer").can_manage_users?).to be false
      expect(build(:user, role: "read_only").can_manage_users?).to be false
    end
  end
end
