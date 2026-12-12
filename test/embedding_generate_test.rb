# frozen_string_literal: true

require_relative "test_helper"

class EmbeddingGenerateTest < Minitest::Test
  EMBEDDINGS = Jekyll::EmbeddingsGenerator::Embeddings
  INPUT = EMBEDDINGS::Input

  Response = Struct.new(:parsed_response) do
    def success?
      true
    end
  end

  def setup
    Jekyll::EmbeddingsGenerator::TestHelpers.stub_config("openai_api_key" => "test-api-key")
  end

  def test_short_input_uses_existing_scalar_api_shape
    request_body = nil
    response = Response.new({ "data" => [{ "index" => 0, "embedding" => [0.1, 0.2] }] })

    HTTParty.stub(:post, lambda { |_url, options|
      request_body = JSON.parse(options.fetch(:body))
      response
    }) do
      assert_equal [0.1, 0.2], EMBEDDINGS.generate_embeddings("short content")
    end

    assert_equal "short content", request_body.fetch("input")
  end

  def test_long_input_is_batched_and_chunk_vectors_are_weighted_together
    content = "a" * (INPUT::MAX_INPUT_BYTES * 2)
    request_body = nil
    response = Response.new({
      "data" => [
        { "index" => 0, "embedding" => [1.0, 0.0] },
        { "index" => 1, "embedding" => [0.0, 1.0] },
      ],
    })

    HTTParty.stub(:post, lambda { |_url, options|
      request_body = JSON.parse(options.fetch(:body))
      response
    }) do
      assert_equal [0.5, 0.5], EMBEDDINGS.generate_embeddings(content)
    end

    chunks = request_body.fetch("input")
    assert_equal 2, chunks.length
    assert(chunks.all? { |chunk| chunk.bytesize <= INPUT::MAX_INPUT_BYTES })
  end

  def test_long_input_is_sent_in_api_batches_of_at_most_32_chunks
    content = "z" * (INPUT::MAX_INPUT_BYTES * 33)
    request_sizes = []

    HTTParty.stub(:post, lambda { |_url, options|
      input = JSON.parse(options.fetch(:body)).fetch("input")
      request_sizes << (input.is_a?(Array) ? input.length : 1)
      Response.new({
        "data" => Array.new(request_sizes.last) do |index|
          { "index" => index, "embedding" => [1.0, 0.0] }
        end,
      })
    }) do
      assert_equal [1.0, 0.0], EMBEDDINGS.generate_embeddings(content)
    end

    assert_equal [32, 1], request_sizes
  end
end
