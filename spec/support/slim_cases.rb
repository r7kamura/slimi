# frozen_string_literal: true

module SlimComparison
  CASES = [
    { id: 'splat-empty-parens', group: 'empty-splat', source: "div(*)\n" },
    { id: 'splat-empty-brackets', group: 'empty-splat', source: "div[*]\n" },
    { id: 'splat-empty-after-tag', matching: true, group: 'empty-splat', source: "div *\n" },
    { id: 'splat-star-only', group: 'empty-splat', source: "*\n" },
    { id: 'splat-empty-hash', matching: true, group: 'empty-splat', source: "div *{}\n" },
    { id: 'splat-nil', group: 'empty-splat', source: "div *nil\n" },
    { id: 'splat-empty-array', matching: true, group: 'empty-splat', source: "div *[]\n" },
    { id: 'splat-normal', matching: true, group: 'empty-splat', source: "div *{id: 'a'}\n" },

    { id: 'interp-unclosed-tag', matching: true, group: 'unclosed-interp', source: "p \#{name\n" },
    { id: 'interp-unclosed-text', matching: true, group: 'unclosed-interp', source: "| \#{name\n" },
    { id: 'interp-unclosed-attr', group: 'unclosed-interp', source: "p title=\"\#{name\"\n" },
    { id: 'interp-unclosed-raw', matching: true, group: 'unclosed-interp', source: "p \#{{name\n" },
    { id: 'interp-closed', matching: true, group: 'unclosed-interp', source: "p \#{name}\n", locals: { name: 'Ada' } },
    { id: 'interp-escaped', matching: true, group: 'unclosed-interp', source: "p \\\#{name}\n" },
    { id: 'interp-unclosed-nested', matching: true, group: 'unclosed-interp', source: "p \#{ {a: 1}\n" },

    { id: 'err-unknown-indicator', group: 'error-column', source: "%p\n" },
    { id: 'err-empty-attr', group: 'error-column', source: "p title=\n" },
    { id: 'err-empty-attr-multibyte', group: 'error-column', source: "section\n  p title=\"日本\" id=\n" },
    { id: 'err-indent', group: 'error-column', source: "p\n   b\n  a\n" },
    { id: 'err-unclosed-attr-string', group: 'error-column', source: "div[\n  class=\"a\"\n" },
    { id: 'err-unclosed-attr-delim', group: 'error-column', source: "p(title=\"a\"\n" },
    { id: 'err-unknown-second-line', group: 'error-column', source: "div\n  $\n" },
    { id: 'err-unclosed-interp', matching: true, group: 'error-column', source: "p \#{name\n" },
    { id: 'err-empty-splat', group: 'error-column', source: "div(*)\n" },

    { id: 'class-array-inner-empty', matching: true, group: 'class-empty', source: "p class=['a', '', 'b']\n" },
    { id: 'class-array-leading-empty', matching: true, group: 'class-empty', source: "p class=['', 'a']\n" },
    { id: 'class-array-trailing-empty', matching: true, group: 'class-empty', source: "p class=['a', '']\n" },
    { id: 'class-array-only-empty', matching: true, group: 'class-empty', source: "p class=['', '']\n" },
    { id: 'class-array-nil', matching: true, group: 'class-empty', source: "p class=['a', nil, 'b']\n" },
    { id: 'class-array-nested-empty', matching: true, group: 'class-empty', source: ".alpha class=\"beta\" class=[[\"\"], :gamma, nil, :delta, [true, false]]\n" },
    { id: 'class-splat-inner-empty', matching: true, group: 'class-empty', source: "p *{class: ['a', '', 'b']}\n" },
    { id: 'class-splat-leading-empty', matching: true, group: 'class-empty', source: "p *{class: ['', 'a']}\n" },
    { id: 'class-splat-trailing-empty', matching: true, group: 'class-empty', source: "p *{class: ['a', '']}\n" },
    { id: 'class-splat-only-empty', matching: true, group: 'class-empty', source: "p *{class: ['', '']}\n" },
    { id: 'class-splat-nil-empty', matching: true, group: 'class-empty', source: "p *{class: ['a', nil, '', 'b']}\n" },
    { id: 'class-mixed-empty', matching: true, group: 'class-empty', source: "p class=['a'] class=['', 'b']\n" },
    { id: 'class-static-empty-then-dynamic', matching: true, group: 'class-empty', source: "p class='' class='b'\n" },

    { id: 'ruby-inline-hash', group: 'inline-ruby', source: "ruby: a = { b: 1 }\n= a[:b]\n" },
    { id: 'ruby-inline-assign', matching: true, group: 'inline-ruby', source: "ruby: a = 1\n= a\n" },
    { id: 'ruby-block-hash', matching: true, group: 'inline-ruby', source: "ruby:\n  a = { b: 1 }\n= a[:b]\n" },
    { id: 'ruby-dash-hash', matching: true, group: 'inline-ruby', source: "- a = { b: 1 }\n= a[:b]\n" },
    { id: 'ruby-inline-puts-hash', group: 'inline-ruby', source: "ruby: visible = { b: 1 }[:b]\n= visible\n" },
    { id: 'javascript-inline-colon', matching: true, group: 'inline-ruby', source: "javascript: alert({a: 1})\n" },

    { id: 'js-bracket-only', matching: true, group: 'js-attrs', source: "javascript[type=\"module\"]:\n  foo\n" },
    { id: 'js-bracket-then-id', matching: true, group: 'js-attrs', source: "javascript[type=\"module\"] id=\"app\":\n  foo\n" },
    { id: 'js-bracket-then-ruby-id', matching: true, group: 'js-attrs', source: "javascript[type=\"module\"] id=(1 + 1):\n  foo\n" },
    { id: 'js-bracket-colon-in-value', matching: true, group: 'js-attrs', source: "javascript[title=\"a: b\"]:\n  foo\n" },
    { id: 'js-paren-then-id', matching: true, group: 'js-attrs', source: "javascript(type=\"module\") id=\"app\":\n  foo\n" },
    { id: 'js-space-attrs', matching: true, group: 'js-attrs', source: "javascript type=\"module\" id=\"app\":\n  foo\n" },
    { id: 'js-bracket-no-colon', group: 'js-attrs', source: "javascript[title=\"a: b\"]\n" },
    { id: 'js-bracket-interp', matching: true, group: 'js-attrs', source: "javascript[type=\"\#{kind}\"] id=\"app\":\n  foo\n", locals: { kind: 'module' } }
  ].freeze
end
