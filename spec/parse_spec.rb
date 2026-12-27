# frozen_string_literal: true

require 'json'

RSpec.describe Slimi, '.parse' do
  def outline(node, indent = '')
    line = indent + node.class.name.delete_prefix('Slimi::').delete_suffix('Node')
    line += " #{node.slice.to_json} #{node.content_location.slice.to_json}" if node.is_a?(Slimi::RubyNode)
    [line, *node.each_child.map { |child| outline(child, "#{indent}  ") }].join("\n")
  end

  File.read(File.expand_path('../docs/slim_specification.md', __dir__)).split(/^## /).drop(1).each do |section|
    it section.lines.first.chomp do
      blocks = section.scan(/^```(\w+)\n(.*?)\n```$/m).to_h
      source = blocks.fetch('slim')
      result = described_class.parse(source)
      if blocks.key?('diagnostic')
        expect(result.document).to be_nil
        diagnostic = result.diagnostics.fetch(0)
        location = diagnostic.location
        expect("#{diagnostic.message.split.first} #{location.start_offset}...#{location.end_offset}").to eq(blocks.fetch('diagnostic'))
      else
        expect(result).to be_success
        expect(outline(result.document)).to eq(blocks.fetch('text'))
        expect(eval(Slimi::Engine.new.call(source))).to eq(blocks.fetch('html'))
      end
    end
  end

  it 'keeps original character and byte offsets across CRLF' do
    source = "p 日本\r\np \#{name}\r\n== value  \r\n"
    document = described_class.parse(source).document
    interpolation, output = document.each_descendant(type: Slimi::RubyNode).to_a
    expect(document.slice).to eq(source)
    expect(interpolation.slice).to eq('#{name}')
    location = interpolation.content_location
    expect([location.start_offset, location.end_offset]).to eq([10, 14])
    expect([location.start_byte, location.end_byte]).to eq([14, 18])
    expect(source.byteslice(location.start_byte...location.end_byte)).to eq('name')
    expect(output.slice).to eq('== value  ')
    expect(output.content_location.slice).to eq('value')
  end

  it 'reports the leading BOM without stripping it' do
    result = described_class.parse("\uFEFF= name")
    expect(result).not_to be_success
    expect(result.diagnostics.first.location.start_offset).to eq(0)
  end
end
