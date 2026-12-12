# frozen_string_literal: true

require_relative "test_helper"

class EmbeddingInputTest < Minitest::Test
  INPUT = Jekyll::EmbeddingsGenerator::Embeddings::Input

  def test_keeps_short_input_as_a_single_chunk
    content = "short post"

    assert_equal [content], INPUT.chunks(content)
  end

  def test_splits_long_input_without_losing_content_or_exceeding_byte_limit
    content = ("paragraph text " * 1_000) + ("x" * (INPUT::MAX_INPUT_BYTES * 2))

    chunks = INPUT.chunks(content)

    assert_equal content, chunks.join
    assert_operator chunks.length, :>, 1
    assert(chunks.all? { |chunk| chunk.bytesize <= INPUT::MAX_INPUT_BYTES })
  end

  def test_splits_multibyte_input_on_valid_encoding_boundaries
    content = "漢字🌐" * (INPUT::MAX_INPUT_BYTES * 2)

    chunks = INPUT.chunks(content)

    assert_equal content, chunks.join
    assert chunks.all?(&:valid_encoding?)
    assert(chunks.all? { |chunk| chunk.bytesize <= INPUT::MAX_INPUT_BYTES })
  end
end
