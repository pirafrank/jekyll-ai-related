# frozen_string_literal: true

require "httparty"
require "json"
require_relative "fingerprint"
require_relative "input"

module Jekyll
  module EmbeddingsGenerator
    module Embeddings
      class << self
        include Jekyll::EmbeddingsGenerator

        def generate_embeddings(text)
          chunks = Input.chunks(text)
          Jekyll.logger.info "Embeddings Generator:", "Splitting #{text.bytesize} bytes into #{chunks.length} chunks for OpenAI" if chunks.length > 1

          vectors = chunks.each_slice(Input::MAX_BATCH_SIZE).flat_map do |batch|
            request_embeddings(batch)
          end
          return vectors.first if chunks.length == 1

          combine_embeddings(vectors, chunks)
        end

        private

        def request_embeddings(chunks)
          input = chunks.length == 1 ? chunks.first : chunks
          response = HTTParty.post(
            "https://api.openai.com/v1/embeddings",
            :headers => {
              "Authorization" => "Bearer #{Jekyll::EmbeddingsGenerator.config["openai_api_key"]}",
              "Content-Type"  => "application/json",
            },
            :body    => {
              :model => EMBEDDING_MODEL,
              :input => input,
            }.to_json
          )

          unless response.success?
            message = response.parsed_response.dig("error", "message")
            raise "OpenAI API error: #{message || response.body}"
          end

          response.parsed_response.fetch("data")
            .sort_by { |item| item["index"] || 0 }
            .map { |item| item.fetch("embedding") }
        end

        def combine_embeddings(vectors, chunks)
          dimensions = vectors.first.length
          unless vectors.length == chunks.length && vectors.all? { |vector| vector.length == dimensions }
            raise "OpenAI returned inconsistent embedding vectors for input chunks"
          end

          total_bytes = chunks.sum(&:bytesize).to_f
          Array.new(dimensions) do |dimension|
            vectors.each_with_index.sum do |vector, index|
              vector[dimension] * chunks[index].bytesize / total_bytes
            end
          end
        end
      end
    end
  end
end
