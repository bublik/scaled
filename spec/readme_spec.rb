# frozen_string_literal: true

RSpec.describe "README API examples" do
  let(:readme) { File.read(File.expand_path("../README.md", __dir__)) }

  it "includes response examples for each documented API request" do
    request_sections = [
      "### List devices",
      "### Get one device",
      "### List keys",
      "### Read configuration logs",
      "### Read network logs"
    ]

    request_sections.each do |section_title|
      expect(readme).to include(section_title)
    end

    expect(readme.scan("Example server response:").size).to be >= request_sections.size
    expect(readme.scan("```json").size).to be >= request_sections.size
  end
end
