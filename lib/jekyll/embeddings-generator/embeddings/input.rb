# frozen_string_literal: true

module Jekyll
  module EmbeddingsGenerator
    module Embeddings
      module Input
        # Keep each UTF-8 input below the model's 8,192-token limit using a
        # conservative byte ceiling; byte-level tokenizers cannot emit more
        # tokens than input bytes.
        MAX_INPUT_BYTES = 7_000
        MAX_BATCH_SIZE = 32
        CHUNKING_VERSION = "byte-chunks-v1"

        class << self
          def chunked?(text)
            text.bytesize > MAX_INPUT_BYTES
          end

          def chunks(text)
            raise ArgumentError, "Embedding input must be valid UTF-8" unless text.valid_encoding?
            return [text] unless chunked?(text)

            remaining = text.dup
            result = []
            until remaining.empty?
              prefix = valid_prefix(remaining)
              boundary = split_boundary(prefix)
              result << remaining.slice!(0, boundary)
            end
            result
          end

          private

          def valid_prefix(text)
            prefix = text.byteslice(0, MAX_INPUT_BYTES)
            prefix = prefix.byteslice(0, prefix.bytesize - 1) until prefix.valid_encoding?
            prefix
          end

          def split_boundary(prefix)
            whitespace = prefix.rindex(%r!\s!)
            return prefix.length unless whitespace && whitespace > prefix.length / 2

            whitespace + 1
          end
        end
      end
    end
  end
end
