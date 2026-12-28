# frozen_string_literal: true

require 'open3'
require 'slim'

RSpec.describe Slimi::Cli do
  def run_cli(command, source)
    Open3.capture3(RbConfig.ruby, File.expand_path('../../exe/slimi', __dir__), command, stdin_data: source)
  end

  it 'renders standard input like Slim' do
    source = 'p= "<&"'
    output, errors, status = run_cli('render', source)
    expect(status).to be_success
    expect(errors).to be_empty
    expect(output).to eq("#{Slim::Template.new { source }.render}\n")
  end

  %w[compile erb parse render].each do |command|
    it "reports the invalid character and exits unsuccessfully for #{command}" do
      output, errors, status = run_cli(command, "div\n  $\n")
      expect(status).not_to be_success
      expect(output).to be_empty
      expect(errors.lines.size).to eq(3)
      expect(errors).to end_with("(__TEMPLATE__):2:2\n  $\n  ^\n")
    end
  end
end
