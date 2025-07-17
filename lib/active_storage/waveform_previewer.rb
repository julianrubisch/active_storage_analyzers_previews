require "chunky_png"

module ActiveStorage
  class WaveformPreviewer < ActiveStorage::Previewer
    class << self
      def accept?(blob)
        blob.audio?
      end
    end

    def preview(**options)
      waveform = blob.metadata.fetch(:waveform, [])

      width = 640
      height = 240
      center = height / 2

      png = ChunkyPNG::Image.new(width, height, ChunkyPNG::Color::WHITE)

      # produce bars 5 pixels apart
      frame_width = (5 * waveform.size / width).floor

      waveform.each_with_index do |v, idx|
        next unless idx % frame_width == 0

        frame_even = (idx / frame_width).even?

        x = idx * width / waveform.size

        y_val = (v * center).to_i
        y1 = center - y_val
        y2 = center + y_val

        png.rect(x, y1, x+6, y2, 0x4b0082ff, 0x4b0082ff) unless frame_even # we skip every other frame for a nice visual effect, and make the bar a bit wider
      end

      # Write to in-memory buffer
      io = StringIO.new
      png.write(io)
      io.rewind

      yield io: io, filename: "#{blob.filename.base}.png", content_type: "image/png", **options
    end
  end
end
