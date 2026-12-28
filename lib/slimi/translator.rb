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
end
