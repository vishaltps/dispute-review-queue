require "rails_helper"

RSpec.describe CaseAction, type: :model do
  describe "validations" do
    it { should validate_presence_of(:action) }
    it { should validate_presence_of(:actor) }
    it { should belong_to(:dispute) }
  end
end
