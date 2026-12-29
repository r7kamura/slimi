# frozen_string_literal: true

module Slimi
  class Partial
    def initialize(options)
      @directory = ::File.dirname(::File.expand_path(options[:file] || '(slim)'))
      @directories = options.fetch(:include_dirs)
      @parser_options = options.slice(*Compiler::PARSER_OPTIONS)
    end

    def resolve(document, partials = {})
      document.each_descendant(type: TagNode) do |node|
        next unless node.name == 'include'

        partials[node] = parse(node)
        resolve(partials[node], partials)
      end
      partials
    end

    private

    def parse(node)
      name = node.body.map { |child| child.location.slice }.join
      raise ::ArgumentError, 'Invalid include statement' unless node.attributes.empty? && !name.empty?

      path = find(name)
      path ||= find("#{name}.slim") unless name.match?(/\.slim\z/i)
      raise Errors::CompileError, "Missing include #{name}" unless path

      source = ::File.read(path)
      parser = Parser.new(source, **@parser_options)
      result = path.match?(/\.slim\z/i) ? parser.parse : parser.parse_text
      raise TemplateError, result.errors.first unless result.success?

      result.document
    end

    def find(name)
      @directories.each do |directory|
        path = ::File.expand_path(::File.join(directory, name), @directory)
        return path if ::File.file?(path)
      end
      nil
    end
  end
end
