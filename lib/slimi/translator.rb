# frozen_string_literal: true

require 'slimi'

module Slimi
  class Translator
    def self.i18n_text(text)
      ::I18n.t!(text)
    rescue ::I18n::MissingTranslationData
      text
    end

    def self.i18n_key(text)
      ::I18n.t!(text.parameterize.underscore)
    rescue ::I18n::MissingTranslationData
      text
    end
  end

  if defined?(::I18n)
    Engine.set_options(tr: true, tr_fn: '::Slimi::Translator.i18n_text')
  elsif defined?(::GetText)
    Engine.set_options(tr: true, tr_fn: '::GetText._')
  elsif defined?(::FastGettext)
    Engine.set_options(tr: true, tr_fn: '::FastGettext::Translation._')
  end
end
