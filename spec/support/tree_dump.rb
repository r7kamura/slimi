# frozen_string_literal: true

module TreeDump
  def dump_tree(node, indentation = '')
    type = node.class.name.delete_prefix('Slimi::').delete_suffix('Node')
    label = tree_label(node)
    line = label ? "#{type} #{label.inspect}" : type

    children = node.each_child.map { |child| dump_tree(child, "#{indentation}  ") }
    "#{indentation}#{line}\n#{children.join}"
  end

  private

  def tree_label(node)
    case node
    when Slimi::Document then nil
    when Slimi::TagNode, Slimi::EmbeddedNode, Slimi::AttributeNode then node.name
    when Slimi::ScriptNode then "#{node.operator} #{node.ruby_source}"
    else node.slice
    end
  end
end
