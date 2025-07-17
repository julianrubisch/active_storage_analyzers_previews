module ActiveStorage
  class BlurhashAnalyzer < ActiveStorage::Analyzer::ImageAnalyzer::ImageMagick
    attr_accessor :thumbnail

    def metadata
      read_image do |image|
        build_thumbnail(image)
        super.merge blurhash
      end
    end

    def blurhash
      {
        blurhash: ::Blurhash.encode(
          thumbnail.width,
          thumbnail.height,
          pixels
        )
      }
    end

    def build_thumbnail(image)
      # we scale down the image for faster blurhash processing
      @thumbnail ||= MiniMagick::Image.open(
        ::ImageProcessing::MiniMagick.source(image.path).resize_to_limit(200, 200).loader(page: 0).call.path
      )
    end

    def pixels = @thumbnail.get_pixels.flatten

    protected

    def processor = "ImageMagick"
  end
end
