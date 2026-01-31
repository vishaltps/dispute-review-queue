require "rails_helper"

RSpec.describe Charge, type: :model do
  describe "validations" do
    subject { build(:charge) }

    it { should validate_presence_of(:external_id) }
    it { should validate_uniqueness_of(:external_id) }
    it { should validate_presence_of(:amount_cents) }
    it { should validate_numericality_of(:amount_cents).only_integer.is_greater_than_or_equal_to(0) }
    it { should validate_presence_of(:currency) }
  end

  describe "associations" do
    it { should have_many(:disputes).dependent(:restrict_with_error) }
  end

  describe "#amount_dollars" do
    it "converts cents to dollars" do
      charge = build(:charge, amount_cents: 1050)
      expect(charge.amount_dollars).to eq(10.50)
    end
  end
end
