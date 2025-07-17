require_relative "../../lib/active_storage/waveform_analyzer.rb"
require_relative "../../lib/active_storage/waveform_previewer.rb"

require_relative "../../lib/active_storage/blurhash_analyzer.rb"

require_relative "../../lib/active_storage/transformers/image_magick_with_blurhash.rb"

Rails.application.config.active_storage.analyzers.prepend ActiveStorage::WaveformAnalyzer
Rails.application.config.active_storage.analyzers.prepend ActiveStorage::BlurhashAnalyzer

Rails.application.config.active_storage.previewers.prepend ActiveStorage::WaveformPreviewer

ActiveSupport.on_load(:active_storage_blob) do
  ActiveStorage.variant_transformer = ActiveStorage::Transformers::ImageMagickWithBlurhash
end
