# file-access-scan: Ruby and Rails

- **Caps.** Rack has none for the body: cap at the edge. `multipart_part_limit`; CarrierWave `size_range`; Shrine `validate_max_size`; Active Storage ships no validation.
- **Client-controlled.** `content_type`, `original_filename`. **Sniff.** `Marcel::MimeType.for(io)`, Shrine `determine_mime_type`.
- **Served from the app.** CarrierWave's default `public/uploads`.
- **Read sinks.** `send_file`, `File.read`, `IO.read`, `render file:`.
- **Safe path.** `abs = File.expand_path(p, ROOT); abs.start_with?(ROOT + File::SEPARATOR)`; `File.realpath` for links. `Rails.root.join` with an absolute input drops the root.
- **Archives.** `Zip::File`, `Gem::Package::TarReader`, `minitar`.
- **Disposition.** `send_data(data, filename: name)`.
