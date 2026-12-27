# frozen_string_literal: true

require 'json'
require 'stringio'

class SlimExamples
  LANGUAGES = {
    'HTML' => 'html',
    'Interpolations' => 'json',
    'Local variables' => 'json',
    'Options' => 'json',
    'Parse errors' => 'text',
    'Slim' => 'slim',
    'Syntax tree' => 'text'
  }.freeze

  def initialize(markdown)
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
      @heading = line.match(/\A### (\S.*)\z/)&.[](1)
    elsif line == '---'
      finish_example
    elsif LANGUAGES.key?(line)
      read_section(line)
    elsif line.strip.start_with?('```') || (@heading && !line.strip.empty?)
      raise "Unexpected line #{@input.lineno}: #{line}"
    end
  end

  def read_section(label)
    if label == 'Slim'
      raise "Missing example heading at line #{@input.lineno}" unless @heading
      raise "Missing separator before Slim at line #{@input.lineno}" if @blocks

      @title = "#{@heading} (docs/slim_specification.md:#{@input.lineno})"
      @blocks = {}
    end
    raise "Missing Slim before #{label} at line #{@input.lineno}" unless @blocks
    raise "Duplicate #{label} in #{@title}" if @blocks.key?(label)

    @blocks[label] = read_block(label)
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
    validate_tree if @blocks.key?('Syntax tree')
    validate_interpolations if @blocks.key?('Interpolations')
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
      raise "Invalid interpolation pair in #{@title}" unless pair.is_a?(::Array) && pair.size == 2 && pair.last.is_a?(::String) && pair.first == "\#{#{pair.last}}"
    end
    @blocks['Interpolations'] = pairs
  end

  def extract_error
    raise "Unexpected sections in #{@title}" unless @blocks.size == 2
    raise "Expected one error in #{@title}" unless @blocks.fetch('Parse errors').lines.one?

    match = @blocks.fetch('Slim').match(/\A([^👉👈]*)👉👈([^👉👈]*)\z/)
    raise "Expected one error position in #{@title}" unless match

    @blocks['Slim'] = match[1] + match[2]
    @blocks[:position] = [match[1].count("\n") + 1, match[1].rpartition("\n").last.length]
  end
end
