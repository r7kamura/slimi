# frozen_string_literal: true

require 'json'
require 'stringio'

class SlimExamples
  LANGUAGES = {
    'Diagnostic' => 'text',
    'HTML' => 'html',
    'Interpolations' => 'json',
    'Legacy rendering' => 'text',
    'Local variables' => 'json',
    'Options' => 'json',
    'Parse errors' => 'text',
    'Ruby ranges' => 'json',
    'Slim' => 'slim',
    'Slim (JSON)' => 'json',
    'Slim 5.2.2 HTML (JSON)' => 'json',
    'Syntax tree' => 'text'
  }.freeze

  def initialize(markdown, path: '(string)')
    @path = path
    @input = ::StringIO.new(markdown)
    @examples = {}
  end

  def read
    while (line = @input.gets)
      read_line(line.chomp)
    end
    finish_example
    raise 'No Slim examples' if @examples.empty?

    @examples
  end

  private

  def read_line(line)
    if line.start_with?('#')
      finish_example
      @heading = line.match(/\A#### (\S.*)\z/)&.[](1)
    elsif line == '---'
      finish_example
    elsif LANGUAGES.key?(line)
      read_section(line)
    elsif line.strip.start_with?('```') || (@heading && !line.strip.empty?)
      raise "Unexpected line #{@input.lineno}: #{line}"
    end
  end

  def read_section(label)
    if ['Slim', 'Slim (JSON)'].include?(label)
      raise "Missing example heading at line #{@input.lineno}" unless @heading
      raise "Missing separator before Slim at line #{@input.lineno}" if @blocks

      @title = "#{@heading} (#{@path}:#{@input.lineno})"
      @blocks = {}
    end
    raise "Missing Slim before #{label} at line #{@input.lineno}" unless @blocks
    raise "Duplicate #{label} in #{@title}" if @blocks.key?(label)

    content = read_block(label)
    content = ::JSON.parse(content) if label.end_with?(' (JSON)')
    @blocks[label == 'Slim (JSON)' ? 'Slim' : label] = content
  end

  def read_block(label)
    fence = @input.readline
    fence = @input.readline while fence.strip.empty?
    raise "Wrong fence for #{label} in #{@title}" unless fence.chomp == "```#{LANGUAGES.fetch(label)}"

    content = +''
    while (line = @input.readline).chomp != '```'
      raise "Unexpected fence in #{@title}" if line.start_with?('```')

      content << line
    end
    return content if label == 'HTML' && content == "\n"

    raise "Empty #{label} in #{@title}" if content.strip.empty?

    content
  rescue EOFError
    raise "Unclosed #{label} in #{@title}"
  end

  def finish_example
    raise "Missing Slim under #{@heading}" if @heading && !@blocks
    return unless @blocks

    if @blocks.key?('Parse errors')
      extract_error
    else
      validate_rendering
    end
    @examples[@title] = @blocks
    @blocks = nil
  end

  def validate_rendering
    raise "Missing HTML in #{@title}" unless @blocks.key?('HTML')
    raise "Unexpected error markers in #{@title}" if @blocks.fetch('Slim').match?(/[👉👈]/)

    ['Local variables', 'Options'].each do |label|
      @blocks[label] = ::JSON.parse(@blocks.fetch(label, '{}')).transform_keys(&:to_sym)
    end
    raise "Unexpected Diagnostic in #{@title}" if @blocks.key?('Diagnostic')

    validate_tree if @blocks.key?('Syntax tree')
    validate_interpolations if @blocks.key?('Interpolations')
    validate_ruby_ranges if @blocks.key?('Ruby ranges')
    validate_legacy_rendering if @blocks.key?('Legacy rendering')
  end

  def validate_tree
    root, *children = @blocks.fetch('Syntax tree').lines(chomp: true)
    raise "Missing Document in #{@title}" unless root == 'Document'

    children.each do |line|
      raise "Invalid tree line in #{@title}" unless line.match?(/\A(?:  )+[A-Z]\w*(?: ".+")?\z/)
    end
  end

  def validate_interpolations
    pairs = ::JSON.parse(@blocks.fetch('Interpolations'))
    raise "Expected interpolation pairs in #{@title}" unless pairs.is_a?(::Array) && !pairs.empty?

    pairs.each do |pair|
      raise "Invalid interpolation pair in #{@title}" unless pair.is_a?(::Array) && pair.size == 2 && pair.all? { |range| valid_range?(range) }
    end
    @blocks['Interpolations'] = pairs
  end

  def validate_ruby_ranges
    ranges = ::JSON.parse(@blocks.fetch('Ruby ranges'))
    raise "Expected Ruby ranges in #{@title}" unless ranges.is_a?(::Array) && !ranges.empty?

    ranges.each do |range|
      raise "Invalid Ruby range in #{@title}" unless valid_range?(range)
    end
    @blocks['Ruby ranges'] = ranges
  end

  def validate_legacy_rendering
    name = @blocks.fetch('Legacy rendering').chomp
    raise "Invalid Legacy rendering in #{@title}" unless name.match?(/\A[A-Z]\w*Error\z/)
  end

  def valid_range?(range)
    range.is_a?(::Array) && range.size == 3 && range.first.is_a?(::String) && range.drop(1).all?(::Integer)
  end

  def extract_error
    raise "Missing Diagnostic in #{@title}" unless @blocks.key?('Diagnostic')
    raise "Unexpected sections in #{@title}" unless @blocks.size == 3
    raise "Expected one error in #{@title}" unless @blocks.fetch('Parse errors').lines.one?

    extract_position
  end

  def extract_position
    match = @blocks.fetch('Slim').match(/\A([^👉👈]*)👉👈([^👉👈]*)\z/)
    raise "Expected one error position in #{@title}" unless match

    @blocks['Slim'] = match[1] + match[2]
    @blocks[:position] = [match[1].count("\n") + 1, match[1].rpartition("\n").last.length]
  end
end
