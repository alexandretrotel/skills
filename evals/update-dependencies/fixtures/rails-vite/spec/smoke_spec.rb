require "active_support/all"

RSpec.describe "smoke" do
  it "loads ActiveSupport" do
    expect(1.day.to_i).to eq(86_400)
  end
end
