# frozen_string_literal: true

require "digest"
require_relative "input"

module Jekyll
  module EmbeddingsGenerator
    module Embeddings
      EMBEDDING_MODEL = "text-embedding-3-small"

      class << self
        def fingerprint(content)
          strategy = Input.chunked?(content) ? "#{Input::CHUNKING_VERSION}\0" : ""
          payload = "#{EMBEDDING_MODEL}\0#{strategy}#{content}"
          Digest::SHA256.hexdigest(payload)
        end
      end
    end
  end
end
