require "rails_helper"

RSpec.describe Evidence, type: :model do
  describe "validations" do
    it { should validate_presence_of(:kind) }
    it { should belong_to(:dispute) }
  end

  describe "kinds" do
    it "allows text_note kind" do
      evidence = build(:evidence, kind: "text_note")
      expect(evidence).to be_valid
    end

    it "allows file_upload kind" do
      evidence = build(:evidence, kind: "file_upload")
      expect(evidence).to be_valid
    end
  end
end
