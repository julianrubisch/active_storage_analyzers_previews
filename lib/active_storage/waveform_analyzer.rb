module ActiveStorage
  class WaveformAnalyzer < ActiveStorage::Analyzer::AudioAnalyzer
    def metadata
      super.merge waveform
    end

    def waveform
      rms_values = []

      download_blob_to_tempfile do |file|
        IO.popen([ ffmpeg_path,
          "-i", file.path,
          "-ac", "1",
          "-f", "f32le", "-"
        ], "rb") do |io|
          frame_size = 4 # mono, 4 bytes (float32)
          chunk_size = 512 * frame_size # 512 frames

          while chunk = io.read(chunk_size)
            floats = chunk.unpack("e*") # little-endian float32

            next if floats.empty?

            rms = Math.sqrt(floats.sum { _1 ** 2 } / floats.size)
            rms_values << rms
          end
        end
      end

      # optionally store as Base64 packed string to save space
      # { waveform: [ rms_values.pack("e*") ].pack("m0") }

      { waveform: rms_values }
    end

    def ffmpeg_path
        ActiveStorage.paths[:ffmpeg] || "ffmpeg"
    end
  end
end
