require "blurhash"
require "chunky_png"

module ActiveStorage
  module Transformers
    class ImageMagickWithBlurhash < ImageMagick
      private

      def process(file, format:)
        if transformations[:blurhash]
          generate_blurhash_png(transformations[:blurhash])
        else
          super(file, format:)
        end
      end

      def generate_blurhash_png(blurhash)
        raise ArgumentError, "Missing blurhash metadata" unless blurhash

        width = 600
        height = 400

        pixels = decode_blurhash(blurhash, width, height)

        png = ChunkyPNG::Image.new(width, height)
        pixels.each_with_index do |(r, g, b), i|
          x = i % width
          y = i / width
          png[x, y] = ChunkyPNG::Color.rgb(r, g, b)
        end

        tempfile = Tempfile.new(["blurhash", ".png"], binmode: true)
        png.write(tempfile)
        tempfile.rewind

        tempfile
      end

      def decode_blurhash(blurhash, width, height, punch = 1.0)
        size_flag = Blurhash::Base83.decode83(blurhash[0])
        num_y = (size_flag / 9).floor + 1
        num_x = (size_flag % 9) + 1

        raise ArgumentError, "invalid blurhash length" if blurhash.length != 4 + 2 * num_x * num_y

        max_ac = (Blurhash::Base83.decode83(blurhash[1]) + 1) / 166.0
        colors = []

        (0...num_x * num_y).each do |i|
          if i == 0
            value = Blurhash::Base83.decode83(blurhash[2..5])
            colors << decode_dc(value)
          else
            start = 4 + i * 2
            value = Blurhash::Base83.decode83(blurhash[start, 2])
            colors << decode_ac(value, max_ac * punch)
          end
        end

        pixels = []

        (0...height).each do |y|
          (0...width).each do |x|
            r = g = b = 0.0

            (0...num_y).each do |j|
              (0...num_x).each do |i|
                basis = Math.cos(Math::PI * x * i / width) * Math.cos(Math::PI * y * j / height)
                color = colors[j * num_x + i]
                r += color[0] * basis
                g += color[1] * basis
                b += color[2] * basis
              end
            end

            pixels << [
              linear_to_srgb(r),
              linear_to_srgb(g),
              linear_to_srgb(b)
            ]
          end
        end

        pixels
      end

      def decode_dc(value)
        r = value >> 16
        g = (value >> 8) & 255
        b = value & 255
        [srgb_to_linear(r), srgb_to_linear(g), srgb_to_linear(b)]
      end

      def decode_ac(value, max_value)
        quant_r = value / (19 * 19)
        quant_g = (value / 19) % 19
        quant_b = value % 19

        [
          signed_pow((quant_r - 9) / 9.0, 2.0) * max_value,
          signed_pow((quant_g - 9) / 9.0, 2.0) * max_value,
          signed_pow((quant_b - 9) / 9.0, 2.0) * max_value
        ]
      end

      def signed_pow(val, exp)
        val.abs ** exp * (val.negative? ? -1 : 1)
      end

      def srgb_to_linear(value)
        v = value / 255.0
        v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055)**2.4
      end

      def linear_to_srgb(value)
        v = [[0.0, value].max, 1.0].min
        srgb = v <= 0.0031308 ? v * 12.92 : 1.055 * (v ** (1.0 / 2.4)) - 0.055
        (srgb * 255 + 0.5).floor
      end
    end
  end
end
